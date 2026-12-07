#Requires -Version 7.0
param([Parameter(Mandatory)][string]$BundleRoot,[Parameter(Mandatory)][string]$BasePayload,[Parameter(Mandatory)][string]$GameAssemblyPath,[Parameter(Mandatory)][string]$TestRoot)
$ErrorActionPreference='Stop'
$TestRoot=[IO.Path]::GetFullPath($TestRoot)
if(Test-Path -LiteralPath $TestRoot){throw '测试目录必须尚不存在，不覆盖已有数据'}
$gameSource=[IO.Path]::GetFullPath((Split-Path $GameAssemblyPath -Parent)).TrimEnd('\')
if($TestRoot.StartsWith($gameSource+'\',[StringComparison]::OrdinalIgnoreCase) -or $TestRoot -eq $gameSource){throw '禁止在游戏目录进行模拟安装'}
$manifest=Get-Content (Join-Path $BundleRoot 'manifest.json') -Raw|ConvertFrom-Json
if((Get-FileHash -LiteralPath $GameAssemblyPath).Hash -ne $manifest.gameAssemblySha256){throw '测试输入游戏不匹配'}
$game=Join-Path $TestRoot '游戏目录 空格'
New-Item -ItemType Directory -Path $game -Force|Out-Null
Set-Content -LiteralPath (Join-Path $game 'KingdomTwoCrowns.exe') 'fixture only; never execute'
Copy-Item -LiteralPath $GameAssemblyPath -Destination (Join-Path $game 'GameAssembly.dll')
$sentinels=@('BepInEx/config/user.cfg','BepInEx/plugins/OtherMod/other.dll','user-save-sentinel.dat')
foreach($relative in $sentinels){$path=Join-Path $game $relative;New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force|Out-Null;Set-Content -LiteralPath $path ('preserve '+$relative)}
$sentinelHashes=@{};foreach($relative in $sentinels){$sentinelHashes[$relative]=(Get-FileHash (Join-Path $game $relative)).Hash}
function Check($condition,$message){if(!$condition){throw $message}}
function RunInstaller([string]$Phase,[string]$Backup='') {
    $args=@('-NoProfile','-File',(Join-Path $BundleRoot 'install.ps1'),'-GamePath',$game,'-NoPause')
    if($Backup){$args+=@('-Rollback',$Backup)}
    $lines=& (Join-Path $PSHOME 'pwsh.exe') @args 2>&1
    $code=$LASTEXITCODE
    $lines|Set-Content (Join-Path $TestRoot ($Phase+'.log')) -Encoding utf8
    Check ($code -eq 0) "$Phase 安装器退出码 $code；请查看测试日志"
}
function InstalledBackup {Get-ChildItem (Join-Path $game '.install-backups') -Directory|Where-Object {(Get-Content (Join-Path $_.FullName 'installation.json') -Raw|ConvertFrom-Json).status -eq 'installed'}|Sort-Object LastWriteTime -Descending|Select-Object -First 1 -ExpandProperty FullName}
function VerifyPayload {foreach($file in $manifest.files){Check ((Get-FileHash (Join-Path $game $file.path)).Hash -eq $file.sha256) "已安装负载不匹配：$($file.path)"}}
function VerifyPreserved {foreach($relative in $sentinels){Check ((Get-FileHash (Join-Path $game $relative)).Hash -eq $sentinelHashes[$relative]) "用户文件变化：$relative"}}
RunInstaller 'fresh-install';VerifyPayload;VerifyPreserved
$firstBackup=InstalledBackup
RunInstaller 'fresh-rollback' $firstBackup;VerifyPreserved
Check (!(Test-Path (Join-Path $game 'winhttp.dll'))) '首次安装回滚未撤回新加载器'
Check (!(Test-Path (Join-Path $game 'BepInEx/core'))) '首次安装回滚未撤回新 core'
Check (!(Test-Path (Join-Path $game 'dotnet'))) '首次安装回滚未撤回新 dotnet'
foreach($entry in Get-ChildItem -LiteralPath $BasePayload -Force){Copy-Item -LiteralPath $entry.FullName -Destination $game -Recurse -Force}
foreach($relative in @('BepInEx/core/old-extra.dll','BepInEx/interop/previous.dll','BepInEx/cache/previous.bin')){$path=Join-Path $game $relative;New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force|Out-Null;Set-Content -LiteralPath $path 'previous file'}
$before=@(Get-ChildItem -LiteralPath $game -File -Recurse -Force|Where-Object {!$_.FullName.StartsWith((Join-Path $game '.install-backups')+'\',[StringComparison]::OrdinalIgnoreCase)}|ForEach-Object {[pscustomobject]@{path=[IO.Path]::GetRelativePath($game,$_.FullName);hash=(Get-FileHash -LiteralPath $_.FullName).Hash}})
RunInstaller 'upgrade';VerifyPayload;VerifyPreserved
Check (!(Test-Path (Join-Path $game 'BepInEx/core/old-extra.dll'))) '旧 core 混入新前置'
Check (!(Test-Path (Join-Path $game 'BepInEx/interop'))) '旧 interop 未移入备份'
Check (!(Test-Path (Join-Path $game 'BepInEx/cache'))) '旧 cache 未移入备份'
$upgradeBackup=InstalledBackup
RunInstaller 'upgrade-rollback' $upgradeBackup;VerifyPreserved
foreach($file in $before){Check ((Get-FileHash (Join-Path $game $file.path)).Hash -eq $file.hash) "回滚不匹配：$($file.path)"}
$after=@(Get-ChildItem -LiteralPath $game -File -Recurse -Force|Where-Object {!$_.FullName.StartsWith((Join-Path $game '.install-backups')+'\',[StringComparison]::OrdinalIgnoreCase)}|ForEach-Object {[IO.Path]::GetRelativePath($game,$_.FullName)})
Check (@(Compare-Object (@($before.path)|Sort-Object) ($after|Sort-Object)).Count -eq 0) '回滚未恢复准确文件清单'
$record=[ordered]@{PayloadFiles=$manifest.files.Count;FreshInstall=$true;FreshRollback=$true;UpgradeFrom='0.6.18 Complete';Upgrade=$true;ExactRollbackFileCount=$before.Count;ExactRollback=$true;UserSentinelsPreserved=$sentinels.Count;InstallerSHA256=(Get-FileHash (Join-Path $BundleRoot 'install.ps1')).Hash;ManifestSHA256=(Get-FileHash (Join-Path $BundleRoot 'manifest.json')).Hash;RuntimeOrExeExecuted=$false;RealGameInstalled=$false;UacExercised=$false}
$record|ConvertTo-Json -Depth 5|Set-Content (Join-Path $TestRoot 'results.json') -Encoding utf8
$record|ConvertTo-Json -Depth 5
