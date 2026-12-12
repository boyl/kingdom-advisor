#Requires -Version 7.0
[CmdletBinding(DefaultParameterSetName='Check')]
param(
    [Parameter(Mandatory,ParameterSetName='Build')][string]$BuildDirectory,
    [Parameter(ParameterSetName='Build')][string]$GamePath,
    [Parameter(Mandatory,ParameterSetName='Check')][string]$EvidenceDirectory,
    [Parameter(ParameterSetName='Check')][string]$Version,
    [Parameter(ParameterSetName='Check')][datetimeoffset]$StartedUtc,
    [Parameter(Mandatory,ParameterSetName='SelfTest')][switch]$SelfTest
)
$ErrorActionPreference='Stop'
$repo=Split-Path (Split-Path $PSScriptRoot)

function Replace-Once([string]$Text,[string]$Before,[string]$After){
    $offset=$Text.IndexOf($Before,[StringComparison]::Ordinal)
    if($offset -lt 0 -or $offset -ne $Text.LastIndexOf($Before,[StringComparison]::Ordinal)){throw "源码锚点变化，请先复核菜单巡检：$Before"}
    $Text.Replace($Before,$After)
}

if($BuildDirectory){
    if(!$GamePath){$GamePath=Join-Path (Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath 'steamapps/common/Kingdom Two Crowns'}
    $GamePath=(Resolve-Path -LiteralPath $GamePath).Path
    $out=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($BuildDirectory)
    if(Test-Path -LiteralPath $out){throw '请指定尚不存在的独立构建目录。'}
    $parent=(Resolve-Path -LiteralPath (Split-Path $out)).Path
    foreach($root in @($repo,$GamePath)){
        if($parent -eq $root -or $parent.StartsWith($root+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw '测试副本须建在仓库和游戏目录之外。'}
    }
    $plugin=Get-Content -LiteralPath (Join-Path $repo 'src/Plugin.cs') -Raw
    $view=Get-Content -LiteralPath (Join-Path $repo 'src/View.cs') -Raw
    if($plugin -notmatch 'public const string Version="([^"]+)";'){throw '未找到版本号。'}
    $testVersion=($Matches[1] -replace '-.*$','')+'-menu.1'
    $plugin=Replace-Once $plugin $Matches[0] ('public const string Version="'+$testVersion+'";')
    $plugin=Replace-Once $plugin 'public sealed class AdvisorBehaviour :' 'public sealed partial class AdvisorBehaviour :'
    $plugin=Replace-Once $plugin 'Instance=this;Settings=new Settings(Config);' 'Instance=this;Config.SaveOnConfigSet=false;Settings=new Settings(Config);'
    $plugin=Replace-Once $plugin 'UpdateHudPreview(now);' ''
    $plugin=Replace-Once $plugin 'private bool captureUnavailable;' ''
    $plugin=Replace-Once $plugin 'if(captured&&Plugin.Instance.Settings.PreviewCapture.Value&&!Plugin.Instance.Settings.HudPreviewCapture.Value&&reader.State.Playing)' 'if(MenuReady(now))'
    $plugin=Replace-Once $plugin 'Plugin.Instance.Log.LogInfo("Preview locations-to-map: matched="' 'menuMatched=true;Plugin.Instance.Log.LogInfo("Preview locations-to-map: matched="'
    $plugin=Replace-Once $plugin 'previewStage++;previewAt=previewStage>232?float.PositiveInfinity:now+1;' 'MenuStep();previewStage++;previewAt=now+.16f;'
    $plugin=Replace-Once $plugin 'Plugin.Instance.Log.LogError("Read failure: "+ex);' 'StopMenu(ex.Message);Plugin.Instance.Log.LogError("Read failure: "+ex);'
    $plugin=Replace-Once $plugin 'Plugin.Instance.Log.LogError("Rendering stopped: "+ex);' 'StopMenu(ex.Message);Plugin.Instance.Log.LogError("Rendering stopped: "+ex);'
    $plugin=Replace-Once $plugin 'public void OnDestroy(){RestoreHudPreview();' 'public void OnDestroy(){StopMenu("巡检提前结束");RestoreHudPreview();'
    $capture=$plugin.IndexOf('private void Capture(string filename)',[StringComparison]::Ordinal)
    $write=$plugin.IndexOf('private void WriteEvidence()',[StringComparison]::Ordinal)
    if($capture -lt 0 -or $write -le $capture){throw '截图实现变化，停止构建。'}
    $plugin=$plugin.Substring(0,$capture)+'private void Capture(string filename){} '+$plugin.Substring($write)
    $plugin=$plugin.Replace('Path.Combine(Paths.ConfigPath,"KingdomAdvisor"','Path.Combine(MenuRoot,"diagnostics"')
    $view=Replace-Once $view 'else DrawResources(w,top,bottom,state);' 'else DrawResources(w,top,bottom,state); if(Event.current.type==EventType.Repaint)AdvisorBehaviour.MenuPaintedTab=controller.Tab;'
    $probe=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'MenuProbe.cs') -Raw
    $probe=Replace-Once $probe '__MENU_DIRECTORY__' $out.Replace('"','""')
    $src=Join-Path $out 'src'
    New-Item -ItemType Directory -Path $src |Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'build.ps1') -Destination $out
    Get-ChildItem -LiteralPath (Join-Path $repo 'src') -Filter '*.cs' -File | Copy-Item -Destination $src
    # 输入动作清单与岛屿记录也只写入本次测试目录。
    foreach($file in 'Controller.cs','IslandJournal.cs'){
        $path=Join-Path $src $file
        $text=Get-Content -LiteralPath $path -Raw
        Set-Content -LiteralPath $path -Value $text.Replace('Path.Combine(Paths.ConfigPath,"KingdomAdvisor"','Path.Combine(AdvisorBehaviour.MenuRoot,"diagnostics"') -Encoding utf8
    }
    Set-Content -LiteralPath (Join-Path $src 'Plugin.cs') -Value $plugin -Encoding utf8
    Set-Content -LiteralPath (Join-Path $src 'View.cs') -Value $view -Encoding utf8
    Set-Content -LiteralPath (Join-Path $src 'MenuProbe.cs') -Value $probe -Encoding utf8
    & (Join-Path $out 'build.ps1') -GamePath $GamePath
    $dll=Join-Path $out 'package/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll'
    $record=@{version=$testVersion;startedUtc=[datetime]::UtcNow;dllHash=(Get-FileHash -LiteralPath $dll).Hash}
    $record|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $out 'menu-build.json') -Encoding utf8
    Set-Content -LiteralPath (Join-Path $out 'menu.request') -Value $testVersion -Encoding utf8
    "仅用于本机巡检。输出 $dll"
    return
}

function Assert-FinalState($Runtime,[string]$ExpectedVersion,[datetimeoffset]$Earliest){
    $expected=@("version=$ExpectedVersion",'gameState=Playing','playing=True','localPlayers=1','online=False','uiBlockedReason=none',
        'faulted=False','movementLeakFrames=0','releaseGuardCount=0','holdActive=False','overlayOpen=False','mapFocus=False',
        'teleports=0','resourceAdds=0','previewCaptureEnabled=False hudPreviewTarget=none')
    foreach($field in $expected){
        $key=$field.Split('=',2)[0]
        $lines=@($Runtime -match ('^'+[regex]::Escape($key)+'='))
        if($lines.Count -ne 1 -or $lines[0] -ne $field){throw "最终运行状态缺失或不符：$field"}
    }
    $stamp=@($Runtime -match '^utc=')
    if($stamp.Count -ne 1 -or !($Runtime -match '^points=[1-9]\d*$')){throw '本轮运行时间或真实地点缺失。'}
    $time=[datetimeoffset]$stamp[0].Substring(4)
    if($time -lt $Earliest -or $time -gt [datetimeoffset]::UtcNow){throw '运行证据不在本轮菜单测试完成后。'}
}

function Test-KeyboardLog($Log,[datetimeoffset]$Start){
    $sequence=@('True True 2','True False 2','True True 0','True False 0','False False 0','True False 0')
    $index=0
    $entered=$false
    $complete=$false
    $interruptions=0
    $last=$Start
    foreach($line in $Log){
        if($line -notmatch '^(\S+) (.+)$'){throw '键盘巡检日志行缺失时间戳。'}
        $time=[datetimeoffset]$Matches[1]
        $message=$Matches[2]
        if($time -lt $last -or $time -gt [datetimeoffset]::UtcNow){throw '键盘记录过期或顺序无效。'}
        $last=$time
        if($message -match '^STOP '){throw $message}
        if($message -match '^playing points=[1-9]\d* '){$entered=$true;continue}
        if(!$entered){continue}
        if($message -like 'waiting for loaded single player scene *'){$interruptions++;continue}
        if($message -match '^focus=True visible=(True|False) open=(True|False) tab=(\d+) device=键鼠$'){
            $state="$($Matches[1]) $($Matches[2]) $($Matches[3])"
            if($index -lt $sequence.Count -and $state -eq $sequence[$index]){
                $index++
                $lastStep=$time
            }
        }
        if($message -eq 'completed settings, close, catalog, close, hide, show' -and $index -eq $sequence.Count){$complete=$true}
    }
    if(!$complete){throw "键盘巡检未完整结束，已观察到 $index/6 个前台步骤。"}
    if($interruptions){Write-Warning "进入游玩后有 $interruptions 条等待重新进入场景的记录，不能认定全程连续游玩。"}
    return $lastStep
}

function Test-MenuLog($Rows,[datetimeoffset]$Start,[datetimeoffset]$End){
    if($Rows.Count -ne 116 -or $End -gt [datetimeoffset]::UtcNow){throw '菜单巡检需 116 条场景结果和有效结束时间。'}
    $last=$Start
    # 0–127 是四组 16 个操作场景，128–231 是四组 13 次图鉴翻页。
    $tabs=@(2,2,2,2,2,2,2,2,0,0,1,3,4,5,5,-1)
    for($i=0;$i -lt $Rows.Count;$i++){
        $row=$Rows[$i]
        $step=2*$i+1
        if($i -lt 64){$variant=[math]::Floor($i/16);$scene=$i%16}
        else{$variant=[math]::Floor(($i-64)/13);$scene=8}
        $tab=$tabs[$scene]
        $font=if($variant%2){28}else{18}
        $lang=if($variant -lt 2){'en'}else{'zh'}
        $time=[datetimeoffset]$row.utc
        if($time -le $last -or $time -gt $End -or $row.step -ne "$step"){throw "巡检记录乱序或过期，步骤 $step。"}
        $last=$time
        $expected=@{language=$lang;font=$font;painted=$tab;focus=$true;leak=0;open=($tab -ge 0);blocked=($tab -ge 0);
            settingsDropdown=($scene -eq 7);resourceDropdown=($scene -eq 14);linked=($scene -eq 10);matched=($scene -eq 11)}
        if($tab -ge 0){$expected.tab=$tab}
        if($scene -lt 6){$expected.section=$scene}
        if($scene -eq 6){$expected.section=1}
        if($scene -eq 9){$expected.selected=12}
        if(($scene -eq 8 -and $i -lt 64) -or ($i -ge 64 -and ($i-64)%13 -eq 0)){$expected.selected=0}
        if($row.points -notmatch '^[1-9]\d*$'){throw "缺少场景地点，步骤 $step。"}
        foreach($key in $expected.Keys){
            if([string]$row.$key -ne [string]$expected[$key]){throw "步骤 $step 的 $key 应为 $($expected[$key])，实测 $($row.$key)。"}
        }
    }
    return $last
}

if($SelfTest){
    $start=[datetimeoffset]::UtcNow.AddMinutes(-5)
    $stamp=$start.AddSeconds(1).ToString('o')
    $log=@("$stamp playing points=12 day=3 focus=True")
    foreach($state in @('True open=True tab=2','True open=False tab=2','True open=True tab=0','True open=False tab=0','False open=False tab=0','True open=False tab=0')){
        $stamp=([datetimeoffset]$stamp).AddSeconds(1).ToString('o')
        $log+="$stamp focus=True visible=$state device=键鼠"
    }
    $log+="$stamp completed settings, close, catalog, close, hide, show"
    $runtime=@('version=1.0.0',"utc=$stamp",'gameState=Playing','playing=True','points=12','localPlayers=1','online=False','uiBlockedReason=none',
        'faulted=False','movementLeakFrames=0','releaseGuardCount=0','holdActive=False','overlayOpen=False','mapFocus=False',
        'teleports=0','resourceAdds=0','previewCaptureEnabled=False hudPreviewTarget=none')
    $last=Test-KeyboardLog $log $start
    Assert-FinalState $runtime '1.0.0' $last
    $rows=foreach($i in 0..115){
        $scene=if($i -lt 64){$i%16}else{8}
        $variant=if($i -lt 64){[int][math]::Floor($i/16)}else{[int][math]::Floor(($i-64)/13)}
        $tab=[int]('2222222200134559'.Substring($scene,1))
        [pscustomobject]@{utc=$start.AddSeconds($i+1);step=$i*2+1;language=@('en','en','zh','zh')[$variant];font=@(18,28,18,28)[$variant]
            open=($tab -ne 9);blocked=($tab -ne 9);painted=if($tab -eq 9){-1}else{$tab};tab=$tab;focus=$true;leak=0;points=12
            section=if($scene -eq 6){1}else{$scene};selected=if($scene -eq 9){12}else{0};linked=($tab -eq 1);matched=($tab -eq 3)
            settingsDropdown=($scene -eq 7);resourceDropdown=($scene -eq 14)}
    }
    $end=$start.AddSeconds(119)
    $null=Test-MenuLog $rows $start $end
    $negative=@(
        {Test-KeyboardLog ($log -notmatch 'open=True tab=2') $start}
        {Test-KeyboardLog ($log -replace 'focus=True','focus=False') $start}
        {Assert-FinalState ($runtime -replace 'gameState=Playing','gameState=Menu') '1.0.0' $last}
        {Assert-FinalState ($runtime -replace 'movementLeakFrames=0','movementLeakFrames=1') '1.0.0' $last}
        {Assert-FinalState $runtime '1.0.0' $last.AddSeconds(1)}
        {Test-MenuLog $rows[0..114] $start $end}
        {$rows[11].matched=$false;try{Test-MenuLog $rows $start $end}finally{$rows[11].matched=$true}}
        {$rows[2].painted=0;try{Test-MenuLog $rows $start $end}finally{$rows[2].painted=2}}
    )
    foreach($case in $negative){
        try{$null=& $case}catch{continue}
        throw "漏检反例：$case"
    }
    "菜单检查离线自检通过，短、长正例各 1 组，反例 $($negative.Count) 组。"
    return
}

$long=Test-Path -LiteralPath (Join-Path $EvidenceDirectory 'menu-build.json')
$manifest=if($long){'menu-build.json'}else{'install.json'}
$metadata=Get-Content -LiteralPath (Join-Path $EvidenceDirectory $manifest) -Raw |ConvertFrom-Json
if(!$metadata.version -or !$metadata.startedUtc){throw '缺少本轮验收版本或开始时间。'}
if($Version -and $Version -ne $metadata.version){throw '验收版本不匹配。'}
$Version=$metadata.version
if(!$StartedUtc -or $StartedUtc -lt [datetimeoffset]$metadata.startedUtc){$StartedUtc=[datetimeoffset]$metadata.startedUtc}
if($long){
    $failure=Join-Path $EvidenceDirectory 'menu-failed.txt'
    if(Test-Path -LiteralPath $failure){throw (Get-Content -LiteralPath $failure -Raw)}
    $end=[datetimeoffset](Get-Content -LiteralPath (Join-Path $EvidenceDirectory 'menu-complete.txt') -Raw).Trim()
    $rows=Import-Csv -LiteralPath (Join-Path $EvidenceDirectory 'menu-events.csv')
    $last=Test-MenuLog $rows $StartedUtc $end
    $runtime=Get-Content -LiteralPath (Join-Path $EvidenceDirectory 'diagnostics/runtime.txt')
    Assert-FinalState $runtime $Version $last
    "菜单长巡检通过，$Version 共 232 步，116 条场景结果。"
}else{
    $last=Test-KeyboardLog (Get-Content -LiteralPath (Join-Path $EvidenceDirectory 'progress.txt')) $StartedUtc
    $runtime=Get-Content -LiteralPath (Join-Path $EvidenceDirectory 'runtime.txt')
    Assert-FinalState $runtime $Version $last
    "键盘短巡检通过，$Version 已完成设置、关闭、图鉴、关闭、隐藏、恢复，最终无输入泄漏记录。"
}
