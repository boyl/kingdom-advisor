# 菜单功能巡检

从仓库根目录使用 PowerShell 7。脚本有两个用途。短巡检复核前台键盘记录，长巡检构建独立插件并核对游戏内菜单状态。离线自检只用内存样本，不启动游戏。

~~~powershell
pwsh -NoProfile -File ./tools/acceptance/Test-MenuScenarios.ps1 -SelfTest
~~~

## 已录制的前台键盘操作

将 `$session` 指向同一轮的记录目录，包含 `install.json`（`startedUtc`、`version`）、`progress.txt` 和最后一次 `runtime.txt`。可用 `-Version` 和 `-StartedUtc` 指定预期版本和更晚的时间下限。

~~~powershell
pwsh -NoProfile -File ./tools/acceptance/Test-MenuScenarios.ps1 -EvidenceDirectory $session -Version 0.6.19
~~~

依次用 F6 打开设置、再次按 F6 关闭、F7 打开图鉴、再次按 F7 关闭、F4 隐藏界面、F4 恢复。检查的是前台控制器状态变化，日志本身不能鉴别按键由硬件还是自动化发出。复核已有记录时，`progress.txt` 的每行以 ISO 8601 UTC 时间和一个空格开头。先有 `playing points=…`，再有 `focus=True visible=True open=True tab=2 device=键鼠` 等六个状态，最后有 `completed settings, close, catalog, close, hide, show`。只写“已打开设置”等动作名称不足以通过。中途返回主菜单会单独报告，不能据此断言游戏从未中断。

## 从源码构建长巡检副本

需要本机已生成的 BepInEx 互操作程序集。默认从 Steam 注册表定位游戏，可用 `-GamePath` 指向其他安装位置。选择仓库和游戏之外的独立空位置，父目录必须已存在。每次运行都新建目录。

~~~powershell
$trial = Join-Path ([IO.Path]::GetTempPath()) ('kingdom-menu-' + [guid]::NewGuid().ToString('N'))
pwsh -NoProfile -File ./tools/acceptance/Test-MenuScenarios.ps1 -BuildDirectory $trial
$plugin = Join-Path $trial 'package/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll'
~~~

构建脚本将 `src` 和 `build.ps1` 复制到临时目录。它复用 [Plugin.cs](../../src/Plugin.cs) 的 `PreviewCapture`，将截图改为在 [MenuProbe.cs](MenuProbe.cs) 记录控制器状态与 GUI 重绘，使用单独的 `-menu.1` 版本标记。它不会自动安装、启动、进档或退出。不要发布该 DLL，也不要将含有本机路径的副本及诊断文件提交到代码库。

若需要自动进档及退出，可用 [前台驱动](driver/build.ps1) 的 `Menu` 模式，传入上一步的插件路径。向驱动提交单次请求时，输出路径使用同一个 `$trial`，不使用驱动的编译目录。

~~~powershell
$driver = Join-Path $trial 'driver'
pwsh -NoProfile -File ./tools/acceptance/driver/build.ps1 -Mode Menu -PluginPath $plugin -Output $driver
~~~

1. 仅在已备份的单机验收环境中使用该副本。安装和进档由测试驱动处理，确保正式插件与测试插件不会同时加载。原配置需开启界面，关闭 `PreviewCapture` 与 `HudPreviewCapture`。后者是会暂停游戏的另一套 HUD 预览。
2. 保持游戏前台，进入有本地玩家、地点及已知图鉴条目的单人场景。测试副本读取构建目录的一次性 `menu.request`，约 4 秒后开始自动巡检。无需模拟输入。不要操作键盘、鼠标或手柄。切走窗口、场景变化、读取或绘制故障及输入异常都会中止巡检。
3. 等待 `$trial/menu-complete.txt` 或 `$trial/menu-failed.txt`。通常约 45 秒。任何失败标记、记录不全或未完成均不能算通过。退出游戏后由测试驱动恢复正式插件和原有环境，并核对配置与存档。正常游戏仍可能自动存档。
4. 在本机保留同一轮的 `menu-build.json`、`menu-events.csv`、结束标记和 `diagnostics/runtime.txt`，运行复核。

~~~powershell
pwsh -NoProfile -File ./tools/acceptance/Test-MenuScenarios.ps1 -EvidenceDirectory $trial
~~~

巡检将临时配置改动限制在内存中，恢复字号和预览开关，清除语言覆盖并关闭面板。诊断文件、输入动作清单和该副本的岛屿记录均写入构建目录。无需截图。

## 通过条件和边界

- 长巡检按英文 18、英文 28、中文 18、中文 28 四种组合执行。每组先走 16 个场景，覆盖六组设置、列表尾项、字号下拉框、图鉴首项与后续条目、图鉴到地点、地点到地图、岛屿记录、资源页与下拉框、关闭面板。再按每组 13 次图鉴翻页检查边界。超出实际页数的请求应停在末项。232 步中偶数步设置场景，奇数步记录结果，共 116 行，不能将其解释为 116 个不同页面。
- 对照实际打开状态、重绘页签、可见地点、地图定位匹配和输入拦截状态。此检查不证明文字未遮挡、画面无闪烁，也不覆盖手柄硬件或联机操作。资源页只展示，不执行添加。
- 两种巡检均核对最终同版本单人 `Playing`、地点非空、面板及焦点关闭、长按与释放保护解除、无故障、移动泄漏帧为零，未传送或添加资源。短巡检与长巡检分别记录，发布仍需单独验证实际正式制品。

需要自动进入已有测试档并在完成后正常退出时，可选用[一次性驱动](driver/README.md)。Menu 模式使用验收副本，Keyboard 模式在正式插件旁观察键盘操作。
