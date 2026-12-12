#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Root)
$ErrorActionPreference='Stop'
$cases=@(& "$PSScriptRoot/tools/acceptance/map/check-cases.ps1" -Root $Root)
$rides=@($cases|Where-Object scene -eq '附近骑行')
if($cases.Count -ne 12 -or $rides.Count -ne 2){throw '缺少完整的前台骑行场景。'}
foreach($ride in $rides){
    if($ride.movingPairs -lt 120 -or $ride.leftChangePct -lt 90 -or $ride.leftStep95 -le 0 -or $ride.leftStep95 -ge .25 -or $ride.builds -ge $ride.n){
        throw "附近跟随不连续或逐帧重建标签。轮次 $($ride.run)，移动 $($ride.movingPairs) 帧，视野变化 $($ride.leftChangePct)%，非零步长 P95 为 $($ride.leftStep95)，重建 $($ride.builds) 次。"
    }
}
$cases
