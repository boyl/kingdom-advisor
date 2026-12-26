[![Downloads](https://img.shields.io/github/downloads/boyl/kingdom-advisor/total?label=Downloads&color=blue)](https://github.com/boyl/kingdom-advisor/releases) [![Stars](https://img.shields.io/github/stars/boyl/kingdom-advisor?label=Stars)](https://github.com/boyl/kingdom-advisor/stargazers) [![Latest Release](https://img.shields.io/github/v/release/boyl/kingdom-advisor?label=Release)](https://github.com/boyl/kingdom-advisor/releases/latest) [![License](https://img.shields.io/github/license/boyl/kingdom-advisor?label=License)](https://github.com/boyl/kingdom-advisor/blob/HEAD/LICENSE)

# 王国顾问 Kingdom Advisor 0.6.21

[English](README.en.md) · [更新日志](CHANGELOG.md) · [GitHub Releases](https://github.com/boyl/kingdom-advisor/releases) · [Nexus Mods](https://www.nexusmods.com/kingdomtwocrowns/mods/43?tab=files)

《王国：两位君主》的游戏内辅助 Mod。顶部地图显示地点和敌群，左下角显示资源、人口、科技、坐骑和昼夜进度。靠近建筑可查看费用、库存与升级条件。**F6 打开设置，F7 打开图鉴，F4 显示或收起界面。**

## 0.6.21 更新

修复本地双人共用画面或切换分屏时，P1 和 P2 的钱袋数字叠在一起的问题。选择“本次探索”时，同一战役、同一岛屿的已探索范围会在换日、暂停和短暂加载后保留。换存档或换岛后重新计算，不写入游戏存档。

如需自行复测，请参阅 GitHub 仓库中的[地图验收说明](tools/acceptance/map/README.md)。这些工具仅供开发者选用，玩家安装包不包含它们。

## 图鉴和界面

- **法老之地**的内容包括 7 种坐骑、4 件神器和 13 类任务设施。图鉴共 174 条中英双语内容，地图与附近详情提供对应说明，标枪兵单独计数，敌情可识别树上潜伏者。
- **界面绘制**只在重绘时提交装饰和文字，合并图标中同一行的相邻色块。地图每次处理输入时复用当前视口的指针位置与行高。
- **战斗信息**从君主持有的神器类型读取名称，跳过已失效的对象。面板显示坐骑能力就绪与冷却提示。

## 选择安装包

适用于 Windows x64 版游戏，需要 BepInEx 6 Unity IL2CPP。只选一个包。GitHub 的 Source code 压缩包用于查看源码。

| 安装场景 | [GitHub 0.6.21](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.21) | Nexus 手动版 |
|---|---|---|
| 已有正常工作的前置，只更新顾问 | `KingdomAdvisor-0.6.21-ModOnly.zip` · [说明](distribution/README.ModOnly.md) | `ModOnly-Manual` |
| 首次安装或需要整套更换前置 | `KingdomAdvisor-0.6.21-Complete.zip` · [说明](distribution/README.Complete.md) | `Complete-Manual` |

**Complete** 沿用 0.6.18 的修订版 BepInEx 6.0.0-be.788，修订了 `LibCpp2IL.dll` 和 `Cpp2IL.Core.dll`，用于处理首次生成程序集时的 `AndroidManager / RawPropertyType` 错误。[前置兼容性记录](docs/acceptance/bepinex-738-compatibility.md)

**从预览版升级时注意**，本版 Complete 不含旧预览包针对特定游戏版本的 `Il2CppInterop.Runtime.dll` 补丁。ModOnly 只替换顾问 DLL，会保留已安装的前置。游戏更新后，请勿直接套用旧版专用补丁。

## 安装与升级

1. 保存并退出游戏。在 Steam 游戏库中右键游戏，选择“管理 → 浏览本地文件”。能直接看到 `KingdomTwoCrowns.exe` 的目录就是游戏根目录。
2. 升级前，把原顾问 DLL 和 `BepInEx/config/` 备份到游戏目录之外。解压下载的 ZIP，再按下载渠道安装。
   - **GitHub 一键安装**需要 [PowerShell 7 Windows x64 安装包](https://github.com/PowerShell/PowerShell/releases/download/v7.6.6/PowerShell-7.6.6-win-x64.msi)（[微软安装说明](https://learn.microsoft.com/zh-cn/powershell/scripting/install/install-powershell-on-windows)）。双击解压后的 `INSTALL.cmd`，选择游戏根目录。安装器会备份并校验文件。Complete 会替换前置并备份旧生成缓存，保留配置、其他插件和存档。
   - **Nexus 手动安装**无需 PowerShell。ModOnly 将包内 `BepInEx` 合并到游戏根目录，只覆盖顾问 DLL。Complete 请先备份旧前置，再按[手动安装说明](distribution/nexus/README.zh-CN.md)和[目录示意图](distribution/nexus/INSTALLATION.png)放置文件，避免混用新旧核心。
3. 正常启动游戏。前置首次生成程序集可能需要联网下载 Unity 基础库并等待数分钟。进入游戏后按 **F6** 或 **F7** 检查界面。

```text
Kingdom Two Crowns/
├─ KingdomTwoCrowns.exe              游戏原有文件
├─ KingdomTwoCrowns_Data/
├─ winhttp.dll                       共享前置
├─ doorstop_config.ini
├─ .doorstop_version
├─ changelog.txt
├─ dotnet/
└─ BepInEx/
   ├─ core/                          共享前置
   ├─ plugins/KingdomAdvisor/
   │  └─ KingdomAdvisor.dll          顾问插件
   ├─ config/                        运行后生成，升级保留
   └─ interop/                       前置在本机生成
```

手动安装 GitHub ModOnly 时，从 `payload/BepInEx/plugins/KingdomAdvisor/` 取出 DLL，放到上图位置。请勿复制 `payload` 外层目录，也不要形成 `BepInEx/BepInEx`。

**回退与卸载**时先退出游戏。只更新过插件可恢复原 DLL，需要时恢复原配置。替换过前置则按随包说明整套回退，GitHub 安装器的备份位于游戏根目录的 `.install-backups/`。卸载顾问只需移走 `BepInEx/plugins/KingdomAdvisor/`，保留共享前置、其他插件、配置与存档。

## 操作

| 输入 | 功能 |
|---|---|
| F4 / F6 / F7 | 显隐界面 / 设置 / 图鉴 |
| 鼠标 | 拖动卡片，短按地图标记查看详情。启用传送后长按 0.8 秒传送，提前松开取消 |
| 按下左摇杆 | 短按开关面板，长按 0.8 秒切换整个界面。可改键 |
| 左摇杆 / 右摇杆 | 移动角色或在面板导航 / 移动光标 |
| LB、RB / LT、RT | 切换页签 / 翻页 |
| 方向键、A、B | 导航、确认、返回 |

- **图鉴**支持中英文搜索。地图可切换全岛和附近视图，按类型筛选标记。隐藏的地点仍可在列表中查询。“在地图查看”只临时定位，不会传送。岛屿记录显示离岛前最后一次观察的情报。
- **显示**默认开启地图、顾问、附近详情和提醒，背景透明。主面板默认不透明度为 71%。在 F6 的“显示与外观”和“地图标记”中调整。昼夜倒计时按当前速度估算，不预测敌群到达或安全返程时间。
- **语言**默认跟随游戏。中文使用简体中文，其他语言回退英文。可在 F6 → 图鉴与进度 → 语言中切换。
- **玩法辅助**默认 1 倍速，无限钱袋、无限耐力、传送和长按连续购买均默认关闭。连续购买限单机及房主的本机角色，松手即停，法老之地的新任务交互不参与连续投币。**清空所选资源立即生效，没有二次确认。**

## 兼容性与诊断

已在旧版和 Unity 6000.3.8f1 的游戏接口下编译。离线测试覆盖图标、文字位置、地图命中和双人分屏布局。部分 DLC 内容根据公开资料整理，未在本机逐项实测。目前未收到关于这部分内容的问题报告。神器战斗和双机联机的实测覆盖仍有限，此前报告的神器战斗闪退仍可能发生。实际帧率取决于场景和设备。

- 配置文件为 `BepInEx/config/local.kingdom.advisor.cfg`，升级沿用原配置键和已保存的选项。
- 岛屿记录和诊断位于 `BepInEx/config/KingdomAdvisor/`。进入游戏时自动保存首张截图，按 F9 可再次截图。
- 若界面没有出现，先按 F4，再检查 `BepInEx/LogOutput.log` 中是否有 `Kingdom Advisor 0.6.21 loaded`。反馈问题时请附游戏版本、使用的安装包、复现步骤和已去除个人信息的相关日志。

[MIT 许可证](LICENSE) · [第三方说明](distribution/THIRD-PARTY-NOTICES.md)
