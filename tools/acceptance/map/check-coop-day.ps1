#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Root)
$ErrorActionPreference='Stop'
$wallet=@(Import-Csv -LiteralPath (Join-Path $Root 'wallet.csv'))
$visits=@(Import-Csv -LiteralPath (Join-Path $Root 'visit.csv'))
$visible=@(Import-Csv -LiteralPath (Join-Path $Root 'visible.csv'))
function Assert-NumericRows($Rows,[string[]]$Columns) {
    if(!$Rows.Count){throw '缺少样本。'}
    foreach($row in $Rows){
        foreach($key in $Columns){
            if($row.$key -notmatch '^-?\d+(\.\d+)?$' -or ![double]::IsFinite([double]$row.$key)){throw "无效数据 $key，第 $($row.frame) 帧"}
        }
    }
}
Assert-NumericRows $wallet frame,scene,player,coins,x,y,width,height,screenW,screenH
Assert-NumericRows $visits frame,island,day,x,min,max
Assert-NumericRows $visible frame,day,x,min,max,count,outside,far

$counts=0,0,0
foreach($pair in $wallet|Group-Object frame){
    $a,$b=$pair.Group
    if($pair.Count -ne 2 -or $a.scene -notin '0','1','2' -or $a.scene -ne $b.scene -or
       $a.player -ne '0' -or $b.player -ne '1' -or $a.coins -ne '1234' -or $b.coins -ne '5678'){throw "第 $($pair.Name) 帧的模拟钱袋归属错误或缺少绘制。"}
    foreach($p in $a,$b){
        if([double]$p.x -lt 0 -or [double]$p.y -lt 0 -or [double]$p.width -le 0 -or [double]$p.height -le 0 -or
           [double]$p.x+[double]$p.width -gt [double]$p.screenW -or [double]$p.y+[double]$p.height -gt [double]$p.screenH){throw '余额绘制矩形无效或越界。'}
    }
    $left,$right=if($a.scene -eq '1'){$b,$a}else{$a,$b}
    if([double]$left.x+[double]$left.width -gt [double]$right.x){throw "第 $($pair.Name) 帧的两个钱袋重叠或左右归属错误。"}
    $counts[[int]$a.scene]++
}
if(($counts|Measure-Object -Minimum).Minimum -lt 10){throw '每种双人视口至少需要 10 帧。'}

$first=$visits[0]
$last=$first
foreach($r in $visits){
    if($r.full -cne 'False' -or $r.island -ne $first.island -or [int]$r.day -lt [int]$last.day -or
       [int]$r.frame -lt [int]$last.frame -or [double]$r.min -gt [double]$last.min+.001 -or
       [double]$r.max -lt [double]$last.max-.001 -or [double]$r.x -lt [double]$r.min -or [double]$r.x -gt [double]$r.max){
        throw "第 $($r.frame) 帧的本次探索范围缩小或运行条件变化。"
    }
    $last=$r
}
if([int]$last.day -le [int]$first.day -or [double]$last.max-[double]$last.min -lt 50){throw '未完成同岛跨天及有效探索。'}
$before=$after=0
foreach($r in $visible){
    if([int]$r.outside -ne 0 -or [int]$r.far -gt [int]$r.count -or [int]$r.far -lt 0){throw '地图显示了未探索位置或计数异常。'}
    if([int]$r.far -gt 0){
        if($r.day -eq $first.day){$before++}
        if($r.day -eq $last.day){$after++}
    }
}
if($before -lt 2 -or $after -lt 2){throw '换日前后缺少距玩家 15 个单位以外的已探索地点。'}
"双人模拟通过。共享全屏、缺少第二相机、正常分屏各 $($counts -join '/') 帧，两个余额均按归属绘制且无重叠。"
"实机跨天通过。第 $($first.day) 天至第 $($last.day) 天，$($visits.Count) 次读取，范围未缩小。换日前后分别 $before 和 $after 次观察到已探索的远处地点。"
