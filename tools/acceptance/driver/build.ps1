#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Map','Menu','Keyboard')][string]$Mode,
    [Parameter(Mandatory)][string]$Output,
    [string]$GamePath,
    [string]$PluginPath
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
if (!$GamePath) {
    $steam = (Get-ItemProperty -LiteralPath 'HKCU:/Software/Valve/Steam').SteamPath
    $GamePath = Join-Path $steam 'steamapps/common/Kingdom Two Crowns'
}
$GamePath = (Resolve-Path -LiteralPath $GamePath).Path
if (!$PluginPath) { $PluginPath = Join-Path $GamePath 'BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll' }
$PluginPath = (Resolve-Path -LiteralPath $PluginPath).Path
$out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
if (Test-Path -LiteralPath $out) { throw 'Output 必须是未使用的新目录。' }
foreach ($dir in $repo, $GamePath) {
    $prefix = [IO.Path]::TrimEndingDirectorySeparator($dir) + [IO.Path]::DirectorySeparatorChar
    if ($out.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) { throw '请在仓库和游戏目录之外构建驱动。' }
}

# 与正式构建使用相同的 Roslyn 和游戏运行库。仅引用验收插件，不加载或安装它。
Add-Type -Path (Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll')
Add-Type -Path (Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll')
$refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
foreach ($name in 'dotnet','BepInEx/core','BepInEx/interop') {
    foreach ($file in Get-ChildItem -LiteralPath (Join-Path $GamePath $name) -File -Filter '*.dll') {
        try { [void][Reflection.AssemblyName]::GetAssemblyName($file.FullName) }
        catch [System.BadImageFormatException] { continue }
        $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($file.FullName))
    }
}
$refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($PluginPath))
$source = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Scenario.cs'))
$parse = [Microsoft.CodeAnalysis.CSharp.CSharpParseOptions]::Default.WithPreprocessorSymbols([string[]]@($Mode.ToUpperInvariant()))
$tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($source,$parse,'Scenario.cs')
$options = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release).WithDeterministic($true)
$compilation = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('LocalAdvisorAcceptance',[Microsoft.CodeAnalysis.SyntaxTree[]]@($tree),$refs,$options)
$stream = [IO.MemoryStream]::new()
try {
    $result = $compilation.Emit($stream)
    $result.Diagnostics | Where-Object Severity -in @('Error','Warning') | ForEach-Object ToString
    if (!$result.Success) { throw '前台驱动编译失败。' }
    $dll = Join-Path $out 'LocalAdvisorAcceptance.dll'
    New-Item -ItemType Directory -Path $out | Out-Null
    [IO.File]::WriteAllBytes($dll,$stream.ToArray())
} finally { $stream.Dispose() }
Get-FileHash -LiteralPath $dll -Algorithm SHA256
