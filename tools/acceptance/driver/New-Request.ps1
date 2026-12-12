#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Map','Menu','Keyboard')][string]$Mode,
    [Parameter(Mandatory)][ValidateRange(1,2147483647)][int]$Island,
    [Parameter(Mandatory)][string]$EvidenceDirectory,
    [Parameter(Mandatory)][string]$DriverDirectory,
    [Parameter(Mandatory)][string]$PluginPath,
    [string]$GamePath
)
$ErrorActionPreference='Stop'
if(!$GamePath){$GamePath=Join-Path (Get-ItemProperty -LiteralPath 'HKCU:/Software/Valve/Steam').SteamPath 'steamapps/common/Kingdom Two Crowns'}
$driver=(Resolve-Path -LiteralPath $DriverDirectory).Path
$evidence=(Resolve-Path -LiteralPath $EvidenceDirectory).Path
$plugin=(Resolve-Path -LiteralPath $PluginPath).Path
$helper=Join-Path $driver 'LocalAdvisorAcceptance.dll'
$marker=Join-Path $driver 'request.once'
foreach($path in @($driver,$evidence)){
    if(!(Test-Path -LiteralPath $path -PathType Container)){throw '证据和驱动目录须已创建。'}
    foreach($parent in @((Join-Path $PSScriptRoot '../../..'),$GamePath)){
        $root=[IO.Path]::TrimEndingDirectorySeparator((Resolve-Path -LiteralPath $parent).Path)
        if($path -eq $root -or $path.StartsWith($root+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw '只在游戏与仓库外的试验目录生成请求。'}
    }
}
if($driver -eq $evidence -or !(Test-Path -LiteralPath $helper -PathType Leaf)){throw '请先在独立新目录构建驱动。'}
foreach($file in $marker,"$marker.used","$evidence/progress.txt","$evidence/frames.csv","$evidence/menu.used","$evidence/install.json"){
    if(Test-Path -LiteralPath $file){throw "不复用已有请求或记录 $file"}
}
Add-Type -Path (Join-Path $GamePath 'BepInEx/core/Mono.Cecil.dll')
$assembly=[Mono.Cecil.AssemblyDefinition]::ReadAssembly($plugin)
try{
    $module=$assembly.MainModule
    $id=$module.Mvid.ToString()
    $version=($module.GetType('KingdomAdvisor.Plugin').Fields|Where-Object Name -eq 'Version').Constant
    if(!$version){throw '无法识别王国顾问。'}
    switch($Mode){
        'Keyboard' {
            if($version -notmatch '^\d+\.\d+\.\d+$' -or @(Get-ChildItem -LiteralPath $evidence -Force).Count){throw '短巡检要求正式 DLL 和空证据目录。'}
        }
        'Menu' {
            $root=($module.GetType('KingdomAdvisor.AdvisorBehaviour').Fields|Where-Object Name -eq 'MenuRoot').Constant
            if($version -notlike '*-menu.*' -or $root -ne $evidence -or !(Test-Path -LiteralPath "$evidence/menu.request")){throw '请使用同轮菜单副本与证据目录。'}
        }
        'Map' {
            $type=$module.GetType('KingdomAdvisor.MapTrial')
            $constructor=$type.Methods|Where-Object Name -eq '.cctor'
            $paths=@($constructor.Body.Instructions|Where-Object {$_.OpCode.Name -eq 'ldstr'}|ForEach-Object Operand)
            if($version -notlike '*-map-trial' -or $paths -notcontains $evidence){throw '请使用同轮地图副本和 live 目录。'}
        }
    }
}finally{$assembly.Dispose()}
$record=[ordered]@{version=$version;startedUtc=[datetime]::UtcNow.ToString('o');dllHash=(Get-FileHash -LiteralPath $plugin).Hash;testHash=(Get-FileHash -LiteralPath $helper).Hash}
$record|ConvertTo-Json|Set-Content -LiteralPath "$evidence/install.json" -Encoding utf8
@($id,$evidence,$Island)|Set-Content -LiteralPath $marker -Encoding utf8
"已在 $driver 生成本轮请求。未安装或启动游戏。"
