# 地图前台性能验收

这组脚本用于开发者本地复测。试验 DLL 会接管单人角色的水平输入，切换地图模式，采样结束后退出游戏。**只能使用已备份的单人测试档**。骑行时游戏可能自动保存。这里的构建和校验命令不会安装插件、启动游戏、选档或恢复备份。

## 构建

在仓库根目录使用 PowerShell 7。每次指定一个全新的试验目录。默认从 Steam 的游戏目录读取编译依赖，也可传 `-GamePath` 指向含 `dotnet` 和 `BepInEx/core` 的目录，传 `-InteropPath` 选择已有的 `BepInEx/interop` 副本。

```powershell
$trial = Join-Path ([IO.Path]::GetTempPath()) ("advisor-" + [guid]::NewGuid().ToString('N'))
./tools/acceptance/map/build-trial.ps1 -OutputRoot $trial
$live = Join-Path $trial 'live'
```

构建器复制当前仓库的 `src/*.cs` 和 `build.ps1`，只在副本中加入采样代码。产物为试验目录下的 `package/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll`，版本带 `-map-trial`。试验版禁用截图。DLL 含本机输出路径，试验目录、日志和存档请留在本机。

## 运行条件

通过独立的验收流程临时替换插件，保留原 DLL、存档和配置的备份。使用 2 倍速、已开启 HUD 的单人测试档，关闭预览模式，选择可折返且有足够地名的岛内路段。保持窗口前台，不操作角色或面板。角色起点若在 x=42 右侧会先向左骑到该位置，随后等待 6 秒。若路段被阻挡，应中止试验并恢复备份。

关图、全岛、附近分别站立，再分别骑行，接着逆序重复，共 12 轮。每轮 9 秒，前 2 秒预热。失焦、离开游戏场景或失去单人本地控制权会暂停采样和模拟输入。进度写入 `live/progress.txt` 与 `live/partial.csv`，结束时才生成 `live/frames.csv`。退出后保存本次的 BepInEx 日志，按验收流程恢复原插件、存档和配置。

## 复核

将本次 `LogOutput.log` 放入 `live`，也可用 `-LogPath` 指定日志路径。默认读取 `live/diagnostics/runtime.txt`，兼容旧的 `live/runtime.txt`。只有帧文件时可追加 `-FramesOnly`，其结果仅证明帧数据符合条件。

```powershell
$table = ./tools/acceptance/map/check-cases.ps1 -Root $live
$table | Format-Table
$table | Export-Csv -LiteralPath (Join-Path $live 'table.csv') -NoTypeInformation
```

每轮至少 150 帧，末帧时间至少 8.5 秒。站立横向跨度不超过 0.25，骑行跨度至少 10，附近骑行视野跨度至少 10。关图时地图计时必须为零，开图时须有地名。脚本同时核对前台状态、轮次顺序、游戏状态、移动输入泄漏、传送、资源添加和报错。

`map95` 是同帧顶部地图绘制累计耗时的 P95，`frame95` 是整帧间隔的 P95，均用毫秒和最近秩法计算。`builds` 为重新分组并测量地名的完整构建次数，复用地名后更新几何的耗时计入 mapMs。附近骑行另列角色实际移动的相邻帧对数 `movingPairs`、其中视野左边界发生变化的百分比 `leftChangePct` 和非零变化绝对值的 P95 `leftStep95`（游戏坐标单位）。这些指标用于同档对照，不设额外通过阈值。

针对附近骑行时的断续跟随，可从仓库根目录执行 `./test-nearby-follow.ps1 -Root $live`。该脚本先跑上述完整核验，再要求两段附近骑行分别有至少 120 对移动帧，视野变化率至少 90%，非零步长 P95 小于 0.25 个世界单位，完整地名构建次数少于帧数。适用于相同路线、2 倍速且骑行范围不贴岛边的测试档。可用[一次性驱动](../driver/README.md)进入已有单人测试档。

## 可选的双人钱袋与跨天检查

在已备份、接近换日的单人测试档上，给构建命令增加 `-CheckCoopAndDay`，再按原流程启动、恢复和检查。使用顾问面板开启、默认位置、正常字号的配置，保留足够的 HUD 空间。

~~~powershell
./tools/acceptance/map/build-trial.ps1 -OutputRoot $trial -CheckCoopAndDay
# 完成前台运行并恢复原插件后
./test-nearby-follow.ps1 -Root $live
./tools/acceptance/map/check-coop-day.ps1 -Root $live
~~~

试验插件只在内存中切换到“本次探索”。前 6 秒给绘制函数传入两份模拟余额 1234 和 5678，覆盖共享全屏、P1 在右且 P2 镜头缺失、原生左右分屏。不会添加角色或修改真实钱袋。wallet.csv 记录重绘时两个数字的屏幕矩形，检查归属、相交、越界与有效帧数。该检查不代替真人本地双人实测。

visit.csv 和 visible.csv 来自单人存档的真实探索区间及显示的地图点。要求运行跨日、同一座岛、已探索范围不回缩，换日前后能看到距角色 15 单位以外的已探索地点，未探索点不可见。未跨天或未达到观察条件时脚本会拒绝，不能把单纯骑行通过当作跨天通过。
