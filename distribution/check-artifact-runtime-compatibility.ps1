#Requires -Version 7.0
param([Parameter(Mandatory)][string]$GamePath)
$ErrorActionPreference='Stop'
$game=Join-Path $GamePath 'GameAssembly.dll'
$runtime=Join-Path $GamePath 'BepInEx/core/Il2CppInterop.Runtime.dll'
if(!(Test-Path -LiteralPath (Join-Path $GamePath 'KingdomTwoCrowns.exe'))){throw '请选择包含 KingdomTwoCrowns.exe 的游戏根目录'}
$gameHash=(Get-FileHash -LiteralPath $game).Hash
$runtimeHash=(Get-FileHash -LiteralPath $runtime).Hash
if($gameHash -ne '9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9'){throw "当前游戏版本尚未审核，不要覆盖前置。GameAssembly SHA-256=$gameHash"}
if($runtimeHash -eq 'A677F206118A3AC591342B46AF172E0B0CA6A00EDD2468E94AB5A1840A1D6D14'){
    '已安装本次 Runtime 候选，无需重复覆盖。此检查不代表游戏行为已验收。'
}elseif($runtimeHash -eq '65AB051A681C2C1E52DF7596FF738BE401AAE72CFF882FF18241CF54A3EA38A4'){
    '兼容检查通过：当前游戏与原版 Runtime 均匹配。退出游戏，按 README 备份后只替换 BepInEx/core/Il2CppInterop.Runtime.dll。'
}else{throw "前置不是本候选针对的原版，不要覆盖其他修订。Runtime SHA-256=$runtimeHash"}
