#Requires -Version 7.0
param([string]$GamePath, [string]$ConfigHashOnly, [switch]$SelfTest)
$ErrorActionPreference='Stop'

# 延续 0.6.18 的验收口径。只比较节名、键名和值，忽略 BepInEx 重写的版本注释和顺序。
function Read-AdvisorConfig([string]$Path){
    $values=@{}
    $section=''
    foreach($line in Get-Content -LiteralPath $Path){
        if($line -match '^\[(.+)\]$'){$section=$Matches[1]}
        elseif($line -match '^([^#=]+?)\s*=\s*(.*)$'){
            $values.Add(($section+'/'+$Matches[1].Trim()),$Matches[2].Trim())
        }
    }
    if($values.Count -ne 54){throw "配置项应为 54 项，实际为 $($values.Count) 项。"}
    [string[]]$keys=$values.Keys
    [Array]::Sort($keys,[StringComparer]::Ordinal)
    $lines=foreach($key in $keys){"$key=$($values[$key])"}
    $bytes=[Text.Encoding]::UTF8.GetBytes(($lines -join [char]10))
    $sha=[Security.Cryptography.SHA256]::Create()
    try{$hash=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}
    finally{$sha.Dispose()}
    return @{hash=$hash;speed=$values['操作便利/游戏速度']}
}
if($ConfigHashOnly){(Read-AdvisorConfig $ConfigHashOnly).hash;return}

Add-Type -Path (Join-Path $PSScriptRoot 'src/Localization.cs')
function Assert-RuntimeEvidence($Approval,$Evidence){
    $record=$Approval.runtime
    $version=$Approval.version
    if($version -notmatch '^\d+\.\d+\.\d+$' -or $Evidence.installed -ne $Approval.dllHash){throw '正式版本号无效或已安装副本不是已验收制品。'}
    $values=@{}
    foreach($line in $Evidence.runtime){
        $parts=$line.Split('=',2)
        if($parts[0] -in @('version','utc','gameState','playing','localPlayers','points','faulted','movementLeakFrames','languagePreference','languageCode','displayLanguage','configuredSpeed','actualTimeScale')){
            $values.Add($parts[0],$parts[1])
        }
    }
    if($values.version -ne $version -or $values.gameState -ne 'Playing' -or $values.playing -ne 'True'){throw "需要 $version 的 Playing 证据，实际为 $($values.version) $($values.gameState)。"}
    if($values.localPlayers -notmatch '^[1-9]\d*$' -or $values.points -notmatch '^[1-9]\d*$'){throw '缺少本地玩家或有效地点。'}
    if($values.faulted -ne 'False' -or $values.movementLeakFrames -ne '0'){throw '故障或输入隔离门禁失败。'}
    $language=if([KingdomAdvisor.Localization]::IsEnglish([int]$values.languagePreference,$values.languageCode,'')){'en'}else{'zh-CN'}
    if(!$values.languagePreference -or !$values.ContainsKey('languageCode') -or $values.displayLanguage -ne $language){throw '语言解析与运行时显示不一致，或诊断预览未结束。'}
    $speed=[string]$record.expectedSpeed
    if($speed -notin @('1','2','4') -or $Evidence.config.speed -ne $speed -or $values.configuredSpeed -ne $speed -or $values.actualTimeScale -ne $speed){throw "游戏配置、运行配置与实际倍率必须同为验收基线 $speed。"}
    if($record.preservedConfigValues -ne 54 -or $Evidence.config.hash -ne $record.configValuesHash){throw '54 项配置未全部保留。'}
    if(!$record.startedUtc -or !$values.utc){throw '缺少本轮启动时间或运行时间。'}
    $start=([datetimeoffset]$record.startedUtc).UtcDateTime
    $utc=([datetimeoffset]$values.utc).UtcDateTime
    $now=[datetime]::UtcNow
    foreach($time in @($utc,$Evidence.runtimeUtc,$Evidence.censusUtc,$Evidence.captureUtc,$Evidence.logUtc)){
        if($time -lt $start -or $time -gt $now){throw '运行记录、场景清单、首张游戏图或加载日志不属于本轮验收。'}
    }
    # 诊断每 10 秒写一次。清单紧随 runtime.txt 写入，不能拿上一轮清单补缺。
    if([math]::Abs(($Evidence.runtimeUtc-$utc).TotalSeconds) -gt 2 -or [math]::Abs(($Evidence.censusUtc-$utc).TotalSeconds) -gt 2){throw '运行记录与场景清单不是同一次诊断快照。'}
    if(!$Evidence.hasPayable){throw '场景清单缺少可交互地点。'}
    if(!$Evidence.isPng){throw '首张游戏图无效。'}
    if(!$Evidence.log.Contains("Kingdom Advisor $version loaded;") -or !$Evidence.log.Contains('Chainloader startup complete')){throw '缺少同版本加载日志或启动完成记录。'}
}

if($SelfTest){
    # 使用已归档的 0.6.18 实机记录作正例，在内存中替换单项，绝不写入游戏目录。
    $fixture=Join-Path $PSScriptRoot 'docs/acceptance/evidence/release-0618'
    $runtime=Get-Content -LiteralPath (Join-Path $fixture 'release-runtime.txt')
    $sample=([datetimeoffset](($runtime -match '^utc=') -replace '^utc=','')[0]).UtcDateTime
    $start=$sample.AddMinutes(-1)
    $approval=@{version='0.6.18';dllHash='sample';runtime=@{startedUtc=$start;expectedSpeed=2;preservedConfigValues=54;configValuesHash='before'}}
    $valid=@{runtime=$runtime;runtimeUtc=$sample;censusUtc=$sample;captureUtc=$start;logUtc=$start;hasPayable=$true;isPng=$true
        installed='sample';config=@{hash='before';speed='2'};log=Get-Content -LiteralPath (Join-Path $fixture 'release-loader.txt') -Raw}
    Assert-RuntimeEvidence $approval $valid
    $cases=@(
        @{runtime=$runtime -replace '^gameState=Playing','gameState=Menu'}
        @{runtime=$runtime -replace '^version=.*','version=0.6.17'}
        @{runtime=$runtime -replace '^configuredSpeed=2','configuredSpeed=1'}
        @{runtime=$runtime -replace '^actualTimeScale=2','actualTimeScale=1'}
        @{runtime=$runtime -replace '^points=.*','points=0'}
        @{runtime=$runtime -replace '^localPlayers=.*','localPlayers=0'}
        @{config=@{hash='changed';speed='2'}}
        @{censusUtc=$start.AddSeconds(-1)}
        @{censusUtc=$sample.AddSeconds(-10)}
        @{captureUtc=$start.AddSeconds(-1)}
        @{hasPayable=$false}
        @{installed='another'}
        @{log='Chainloader startup complete'}
    )
    foreach($change in $cases){
        $invalid=$valid.Clone()
        foreach($key in $change.Keys){$invalid[$key]=$change[$key]}
        try{Assert-RuntimeEvidence $approval $invalid}catch{continue}
        throw "反例未被拒绝：$($change.Keys)"
    }
    "实机门禁自检通过，1 个归档正例，$($cases.Count) 个反例。"
    return
}

if(!$GamePath){
    $steamPath=(Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath
    $GamePath=Join-Path $steamPath 'steamapps/common/Kingdom Two Crowns'
}
$approval=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'release-acceptance.json') -Raw | ConvertFrom-Json
$bep=Join-Path $GamePath 'BepInEx'
$diag=Join-Path $bep 'config/KingdomAdvisor'
$runtime=Get-Item -LiteralPath (Join-Path $diag 'runtime.txt')
$census=Get-Item -LiteralPath (Join-Path $diag 'object-census.tsv')
$capture=Get-Item -LiteralPath (Join-Path $diag 'first-gameplay.png')
$log=Get-Item -LiteralPath (Join-Path $bep 'LogOutput.log')
$signature=Get-Content -LiteralPath $capture.FullName -AsByteStream -TotalCount 8
$payable=Import-Csv -LiteralPath $census.FullName -Delimiter ([char]9) | Where-Object {$_.kind -eq 'payable' -and $_.raw -and $_.nativeType} | Select-Object -First 1
$evidence=@{
    installed=(Get-FileHash -LiteralPath (Join-Path $bep 'plugins/KingdomAdvisor/KingdomAdvisor.dll')).Hash
    config=Read-AdvisorConfig (Join-Path $bep 'config/local.kingdom.advisor.cfg')
    runtime=Get-Content -LiteralPath $runtime.FullName
    log=Get-Content -LiteralPath $log.FullName -Raw
    runtimeUtc=$runtime.LastWriteTimeUtc;censusUtc=$census.LastWriteTimeUtc
    captureUtc=$capture.LastWriteTimeUtc;logUtc=$log.LastWriteTimeUtc
    hasPayable=[bool]$payable;isPng=($capture.Length -gt 8 -and [BitConverter]::ToString($signature) -eq '89-50-4E-47-0D-0A-1A-0A')
}
Assert-RuntimeEvidence $approval $evidence
"实机门禁通过，$($approval.version) Playing，倍率 $($approval.runtime.expectedSpeed)，54 项配置保持不变。"
