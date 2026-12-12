#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Root,
    [string]$LogPath,
    [switch]$FramesOnly
)
$ErrorActionPreference = 'Stop'
$order = 0,2,4,1,3,5,5,3,1,4,2,0
$names = '关图站立','关图骑行','全岛站立','全岛骑行','附近站立','附近骑行'
function Get-TrialP95([double[]]$Values) {
    if (!$Values.Count) { return $null }
    [Array]::Sort($Values)
    return $Values[[int][math]::Ceiling($Values.Count * .95) - 1]
}
function Get-TrialSpan([double[]]$Values) {
    $range = $Values | Measure-Object -Minimum -Maximum
    return [math]::Round($range.Maximum - $range.Minimum, 3)
}

if (!$FramesOnly) {
    $runtime = Join-Path $Root 'diagnostics/runtime.txt'
    if (!(Test-Path -LiteralPath $runtime)) { $runtime = Join-Path $Root 'runtime.txt' }
    $stats = Get-Content -LiteralPath $runtime
    foreach ($required in 'gameState=Playing','playing=True','online=False','localPlayers=1','faulted=False',
                           'movementLeakFrames=0','actualTimeScale=2','resourceAdds=0','teleports=0') {
        if ($stats -notcontains $required) { throw "缺少现场条件 $required" }
    }
    if (!$LogPath) { $LogPath = Join-Path $Root 'LogOutput.log' }
    $log = Get-Content -LiteralPath $LogPath -Raw
    if (!$log -or $log -match 'Teleport player=|\[Error|Rendering stopped|Read failure') {
        throw '运行日志缺失、发生额外交互或出现错误，请核对本轮日志。'
    }
} else {
    Write-Warning '只核对帧文件，未验证运行时状态和日志。'
}

$rows = @(Import-Csv -LiteralPath (Join-Path $Root 'frames.csv'))
if (!$rows.Count) { throw '没有有效帧。' }
# 按文件顺序逐段读，不能把错序的场景排序后再当成成功实测。
$cursor = 0
$table = for ($i = 0; $i -lt $order.Count; $i++) {
    $cell = $order[$i]
    $begin = $cursor
    $previousAge = 0
    while ($cursor -lt $rows.Count -and $rows[$cursor].run -ceq "$i") {
        $r = $rows[$cursor]
        foreach ($key in 'age','frameMs','mapMs','x','left','shown','builds') {
            if ($r.$key -notmatch '^-?\d+(\.\d+)?$' -or ![double]::IsFinite([double]$r.$key)) {
                throw "帧数据无效，行 $($cursor + 2)，列 $key"
            }
        }
        $age = [double]$r.age
        if ($r.cell -cne "$cell" -or $r.focused -cne '1' -or $age -lt 2 -or $age -gt 9.01 -or $age -lt $previousAge) {
            throw "轮次、前台状态或预热时间异常，run=$i 行 $($cursor + 2)"
        }
        if ([double]$r.frameMs -lt 0 -or [double]$r.mapMs -lt 0 -or $r.builds -notmatch '^\d+$') {
            throw "计时或重建次数异常，行 $($cursor + 2)"
        }
        if ($cell -le 1 -and [double]$r.mapMs -ne 0) { throw "关图仍产生 DrawMap 样本，run=$i" }
        if ($cell -ge 2 -and [double]$r.shown -lt 1) { throw "地图未正常绘制地名，run=$i" }
        $previousAge = $age
        $cursor++
    }
    if ($cursor - $begin -lt 150 -or $previousAge -lt 8.5) { throw "轮次缺失、有效帧或采样时长不足，run=$i" }
    $group = $rows[$begin..($cursor - 1)]
    $x = [double[]]$group.x
    $left = [double[]]$group.left
    $span = Get-TrialSpan $x
    $camera = Get-TrialSpan $left
    $ride = $cell % 2 -eq 1
    if (($ride -and $span -lt 10) -or (!$ride -and $span -gt .25)) {
        throw "角色实际位移不符合场景，run=$i 位移跨度=$span"
    }
    if ($cell -eq 5 -and $camera -lt 10) { throw "附近骑行视野没有实际平移，run=$i" }

    # 仅统计同段内实际移动的相邻样本。步长取绝对值，转向时正负不相抵。
    $movingPairs = $changePct = $step95 = $null
    if ($cell -eq 5) {
        $movingPairs = 0
        $steps = [Collections.Generic.List[double]]::new()
        for ($j = 1; $j -lt $group.Count; $j++) {
            if ($x[$j] -eq $x[$j-1]) { continue }
            $movingPairs++
            $step = [math]::Abs($left[$j] - $left[$j-1])
            if ($step -gt 0) { $steps.Add([math]::Round($step, 3)) }
        }
        $changePct = [math]::Round(100 * $steps.Count / $movingPairs, 2)
        $step95 = Get-TrialP95 $steps.ToArray()
    }
    [pscustomobject]@{
        run = $i + 1
        scene = $names[$cell]
        n = $group.Count
        span = $span
        camera = $camera
        map95 = Get-TrialP95 $group.mapMs
        frame95 = Get-TrialP95 $group.frameMs
        focus = $true
        movingPairs = $movingPairs
        leftChangePct = $changePct
        leftStep95 = $step95
        builds = ($group.builds | Measure-Object -Sum).Sum
        framesOnly = [bool]$FramesOnly
    }
}
if ($cursor -ne $rows.Count) { throw '12 轮之后仍有未识别的帧。' }
$table
