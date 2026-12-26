#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutputRoot,
    [string]$GamePath,
    [string]$InteropPath,
    [switch]$CheckCoopAndDay
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
if (!$GamePath) {
    $steam = (Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath
    $GamePath = Join-Path $steam 'steamapps/common/Kingdom Two Crowns'
}
$GamePath = (Resolve-Path -LiteralPath $GamePath).Path
if (!$InteropPath) { $InteropPath = Join-Path $GamePath 'BepInEx/interop' }
$InteropPath = (Resolve-Path -LiteralPath $InteropPath).Path
$out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
if (Test-Path -LiteralPath $out) { throw 'OutputRoot 必须是全新目录，不能复用上一次的构建或帧数据。' }
foreach ($dir in $GamePath, $InteropPath, "$repo/src", "$repo/package", "$repo/.git") {
    $prefix = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($dir)) + [IO.Path]::DirectorySeparatorChar
    if ($out.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw "试验目录不能位于 $dir 内。" }
}

# 锚点变动时立即失败，不能把缺失计时或输入探针的副本作为试验 DLL。
function Set-TrialAnchor([string]$Text, [string]$Anchor, [string]$Replacement, [int]$Count = 1) {
    if ([regex]::Matches($Text, [regex]::Escape($Anchor)).Count -ne $Count) {
        throw "无法定位 $Count 处测量锚点，请核对当前源码：$Anchor"
    }
    return $Text.Replace($Anchor, $Replacement)
}

$src = [IO.Directory]::CreateDirectory((Join-Path $out 'src')).FullName
$live = [IO.Directory]::CreateDirectory((Join-Path $out 'live')).FullName
Copy-Item -LiteralPath (Join-Path $repo 'build.ps1') -Destination $out
Get-ChildItem -LiteralPath (Join-Path $repo 'src') -File -Filter '*.cs' | Copy-Item -Destination $src
$template = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'MapTrial.cs'))
$trial = Set-TrialAnchor $template '__MAP_TRIAL_LIVE__' ($live.Replace('"', '""'))
[IO.File]::WriteAllText((Join-Path $src 'MapTrial.cs'), $trial)

$pluginPath = Join-Path $src 'Plugin.cs'
$plugin = [IO.File]::ReadAllText($pluginPath)
if ($plugin -notmatch 'public const string Version="(\d+\.\d+\.\d+)";') { throw '找不到正式版版本号。' }
$version = $Matches[1]
$plugin = Set-TrialAnchor $plugin ('Version="'+$version+'";') ('Version="'+$version+'-map-trial";')
$plugin = Set-TrialAnchor $plugin 'Controller.Update(reader.State);' 'Controller.Update(reader.State); MapTrial.Tick(reader.State,Controller);'
$plugin = Set-TrialAnchor $plugin 'public void Update()' 'public void OnApplicationFocus(bool focused){if(!focused)MapTrial.Pause();} public void Update()'
$plugin = Set-TrialAnchor $plugin 'Plugin.Instance.Log.LogError("Read failure:' 'MapTrial.Pause(); Plugin.Instance.Log.LogError("Read failure:'
$plugin = Set-TrialAnchor $plugin 'Plugin.Instance.Log.LogError("Rendering stopped:' 'MapTrial.Pause(); Plugin.Instance.Log.LogError("Rendering stopped:'
$plugin = Set-TrialAnchor $plugin 'private bool captureUnavailable;' 'private bool captureUnavailable=true;'
$plugin = Set-TrialAnchor $plugin 'Paths.ConfigPath,"KingdomAdvisor"' 'MapTrial.Folder,"diagnostics"' 7
if ($CheckCoopAndDay) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'CoopDayProbe.cs') -Destination $src
    $plugin = Set-TrialAnchor $plugin 'Instance=this;Settings=new Settings(Config);' 'Instance=this;Config.SaveOnConfigSet=false;Settings=new Settings(Config);Settings.FullMap.Value=false;'
    $plugin = Set-TrialAnchor $plugin 'view.Draw(reader.State);' 'view.Draw(CoopDayProbe.Display(reader.State));'
    $plugin = Set-TrialAnchor $plugin 'reader.ReadPlayers();reader.ReadEnemies();' 'reader.ReadPlayers();reader.ReadEnemies();CoopDayProbe.Visit(reader.State);'
}
[IO.File]::WriteAllText($pluginPath, $plugin)

$viewPath = Join-Path $src 'View.cs'
$view = [IO.File]::ReadAllText($viewPath)
$view = Set-TrialAnchor $view 'if(settings.Map.Value&&mapH<=maxCardHeight)' 'if(MapTrial.Mode!=0&&mapH<=maxCardHeight)'
$view = Set-TrialAnchor $view 'else if(!settings.Map.Value){var mapEntry=' 'else if(MapTrial.Mode==0){var mapEntry='
$draw = 'DrawMap(mapRect,s,player,settings.MapTransparent.Value,true,width);'
$view = Set-TrialAnchor $view $draw ('long trialMap=System.Diagnostics.Stopwatch.GetTimestamp();'+$draw+'MapTrial.MapTicks+=System.Diagnostics.Stopwatch.GetTimestamp()-trialMap;')
$view = Set-TrialAnchor $view 'float length=Math.Max(1,right-left),axisY=' 'MapTrial.Left=left;float length=Math.Max(1,right-left),axisY='
$view = Set-TrialAnchor $view 'layout=PreparedMapLayout.Build(' 'long trialLayout=System.Diagnostics.Stopwatch.GetTimestamp();layout=PreparedMapLayout.Build('
$store = 'cache.Layout.Store(projection,s.ExploredRanges,layout);'
$view = Set-TrialAnchor $view $store ($store+'MapTrial.BuildTicks+=System.Diagnostics.Stopwatch.GetTimestamp()-trialLayout;MapTrial.Builds++;')
$view = Set-TrialAnchor $view 'var points=layout.Points;' 'MapTrial.Shown=layout.Placements.Count;var points=layout.Points;'
if ($CheckCoopAndDay) {
    $view = Set-TrialAnchor $view 'GUI.Label(area,content,style);' 'GUI.Label(area,content,style);CoopDayProbe.Label(guiPlayer,guiOrigin,area,content);'
    $view = Set-TrialAnchor $view 'MapTrial.Shown=layout.Placements.Count;' 'MapTrial.Shown=layout.Placements.Count;if(repaint)CoopDayProbe.Map(s,layout);'
}
[IO.File]::WriteAllText($viewPath, $view)

& (Join-Path $out 'build.ps1') -GamePath $GamePath -InteropPath $InteropPath
