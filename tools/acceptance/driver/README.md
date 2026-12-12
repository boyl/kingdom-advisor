# 可选的前台验收驱动

只用于已备份的单人测试档。驱动按当前槽位的“继续游戏”，不会选档或新建游戏。地图探针会临时控制骑行，游戏可能自动保存。请保持游戏前台，不要手动进档或操作角色。键盘短巡检只观察操作后的界面状态。地图和菜单探针也能独立运行。

## 构建

Map 和 Menu 分别使用[地图验收](../map/README.md)和[菜单巡检](../MenuScenarios.md)的验收插件，`$trial` 是对应的构建目录。Keyboard 使用正式版插件。以下命令在仓库根目录使用 PowerShell 7 和已有的 BepInEx 互操作程序集。

~~~powershell
$mode = 'Menu' # Map、Menu 或 Keyboard
$driver = Join-Path ([IO.Path]::GetTempPath()) ('advisor-driver-' + [guid]::NewGuid().ToString('N'))
$root = if ($mode -eq 'Keyboard') { (Get-Location).Path } else { $trial }
$plugin = Join-Path $root 'package/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll'
./tools/acceptance/driver/build.ps1 -Mode $mode -Output $driver -PluginPath $plugin
~~~

`-GamePath` 可指定游戏根目录，默认读取 Steam 注册表。省略 `-PluginPath` 时引用游戏目录内的 `BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll`。`-Output` 须是仓库和游戏目录以外的新目录。构建只输出 `LocalAdvisorAcceptance.dll` 和它的 SHA-256，不安装、不启动游戏，也不写入存档。

## 生成与使用一次性请求

游戏退出后备份存档、当前插件与设置，在游戏目录之外保存。把本轮的 `$plugin` 复制到游戏的 `BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll`。短巡检使用同一正式制品时无需重复复制。检查没有其他顾问副本或旧的 LocalAdvisorAcceptance 目录。

在上面同一个 PowerShell 7 会话执行以下命令，岛号须与当前单人测试档相符。脚本只读取 DLL 元数据，在临时目录写入请求和本轮标识。

~~~powershell
$island = 3 # 示例，按测试档修改
$session = switch ($mode) {
    Map { Join-Path $trial 'live' }
    Menu { $trial }
    Keyboard { (New-Item -ItemType Directory -Path ($driver + '-session')).FullName }
}
./tools/acceptance/driver/New-Request.ps1 -Mode $mode -Island $island -EvidenceDirectory $session -DriverDirectory $driver -PluginPath $plugin
~~~

将 `$driver` 里的 `LocalAdvisorAcceptance.dll` 和 `request.once` 放进游戏的全新 `BepInEx/plugins/LocalAdvisorAcceptance/`，100 秒内从 Steam 启动游戏。保持前台。键盘模式待 `progress.txt` 出现 `playing points=` 后再等 3 秒，逐次操作，每次等一条状态记录。游戏退出后移走临时驱动目录和验收插件，恢复原插件与配置，核对存档。将本轮 `BepInEx/LogOutput.log` 复制到 `$session`。在启动下一次游戏前执行对应核验。

~~~powershell
if ($mode -eq 'Map') {
    ./test-nearby-follow.ps1 -Root $session
} else {
    ./tools/acceptance/Test-MenuScenarios.ps1 -EvidenceDirectory $session
}
~~~

## 请求格式

装卸流程将 `request.once` 放在临时驱动 DLL 旁。文件为 UTF-8 纯文本，恰好三行。

1. 本轮 **KingdomAdvisor.dll** 的模块版本 ID（MVID，GUID 格式）。
2. 证据目录的绝对路径。Map 用 `$trial/live`，Menu 用 `$trial`，Keyboard 用已创建的空目录，允许预先放入本轮 `install.json`。三者均与驱动构建目录分开。
3. 当前存档的岛号，从 1 开始。

请求在插件加载时须为最近 100 秒内写入，且模块、探针类型和证据目录匹配。Menu 还要求同一轮的 `menu.request`，已有结束标记时不会继续。校验通过后驱动将文件改名为 `request.once.used`，同名旧文件会阻止重复执行。每轮单独构建并使用全新的临时目录。不要提交含个人路径的请求、验收插件或运行记录。

## 运行与停止

驱动只在指定岛、单人、本地前台且主菜单可交互时触发一次“继续游戏”。只可关闭一次已识别的 DLC 宣传页。存档冲突、确认、联网等其他弹窗保留给玩家处理。进度写入证据目录的 `progress.txt`。

- Map 确认场景后交给 `MapTrial`，由探针完成采样并退出游戏。
- Menu 等待 `menu-complete.txt` 或 `menu-failed.txt`，在单人场景仍有效且没有菜单阻挡时请求游戏正常退出。失败标记代表本次巡检失败。成功标记也需再用菜单脚本核验。
- Keyboard 要求三段数字版本号且不含地图或菜单探针。保持 2 倍速，进入游戏 3 秒后依次按 **F6、F6、F7、F7、F4、F4**，每次等界面响应。驱动每 0.2 秒观察前台键鼠状态，不发送按键。进入场景满 16 秒且恢复显示超过 3 秒后，驱动刷新并复制本轮 `runtime.txt`，在 `progress.txt` 写入 `completed settings, close, catalog, close, hide, show`，随后请求正常退出。按[短巡检说明](../MenuScenarios.md)使用含版本号和开始时间的 `install.json` 复核。

Keyboard 从驱动开始运行起最多 140 秒。Map 和 Menu 进入场景最多 105 秒，Menu 等待结果另有 105 秒。超时、检测到多人或场景异常时，驱动停止，不会强制结束游戏。若驱动停住，先正常退出游戏，再由装卸流程移除临时驱动与探针、恢复并核对原插件、配置和存档。
