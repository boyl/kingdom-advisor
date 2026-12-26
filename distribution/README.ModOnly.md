# 王国顾问：仅 Mod 资源包（0.6.21）

本包只更新王国顾问。已装可正常运行的预览版前置时，请保留该前置，仅替换插件 DLL。

0.6.21 修复本地双人共用画面或切换分屏时，P1 和 P2 的钱袋数字叠在一起的问题。选择“本次探索”时，同一战役、同一岛屿的已探索范围会在换日、暂停和短暂加载后保留。换存档或换岛后重新计算，不写入游戏存档。

图鉴仍收录 174 条中英文内容，含《法老之地》的坐骑、神器和设施。人口栏单独统计标枪兵，面板保留神器名称和坐骑能力冷却。

可选的[地图与菜单验收工具](https://github.com/boyl/kingdom-advisor/tree/v0.6.21/tools/acceptance)单独放在 GitHub，玩家安装包不含这些工具。

## 前置

需要 BepInEx 6 Unity IL2CPP Windows x64。推荐配套整合包使用的 **#788 + 5b766a3 / Il2CppInterop 1.5.3 + Cpp2IL 属性解析修复**。这是修改过的兼容前置，不是官方原版 #788。官方 #738、#782、#785、#788 仍可能在首次生成时出现 `AndroidManager / RawPropertyType` 空引用；请勿认为直接下载官方 #788 即可解决。

首次安装或遇到上述错误时，请下载 [KingdomAdvisor-0.6.21-Complete.zip](https://github.com/boyl/kingdom-advisor/releases/download/v0.6.21/KingdomAdvisor-0.6.21-Complete.zip)，按[整合包说明](https://github.com/boyl/kingdom-advisor/blob/v0.6.21/distribution/README.Complete.md)安装。Complete 会替换前置，未包含仅适用于特定游戏版本的神器 Runtime 预览补丁。

### 安装 PowerShell 7（GitHub 一键安装版需要）

Windows 10/11 自带的 Windows PowerShell 5.1 不能运行本安装脚本；Windows Terminal 也不代表已安装 PS7。Nexus 手动包不需要此步骤。

1. **直接下载微软官方 Windows x64 安装包：** [PowerShell-7.6.6-win-x64.msi](https://github.com/PowerShell/PowerShell/releases/download/v7.6.6/PowerShell-7.6.6-win-x64.msi)。
2. 备用入口：[PowerShell 官方发布页](https://github.com/PowerShell/PowerShell/releases/tag/v7.6.6) · [微软 Windows 安装指南](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows)。在该版本的 Assets 下选择 `PowerShell-7.6.6-win-x64.msi`。
3. 双击下载的 MSI，按安装向导完成安装，保留默认安装位置及“Add PowerShell to Path”选项。安装 PS7 不会替换系统 PS5.1。
4. 安装完成后关闭之前提示缺少 PS7 的窗口，回到已解压的 Mod 文件夹，重新双击 **INSTALL.cmd**。不要直接双击 `install.ps1`，也不要在 ZIP 内运行。
5. 如果仍提示缺少 PS7，确认开始菜单有“PowerShell 7”，或检查 `C:\Program Files\PowerShell\7\pwsh.exe`；本入口会查找 PATH 和默认安装位置。仍有问题请附错误提示。

## 安装位置与步骤

1. 在 Steam 中右键游戏 → 管理 → 浏览本地文件。安装位置是能直接看到 `KingdomTwoCrowns.exe` 的目录。
2. 正常保存并退出游戏。
3. 解压本包，打开 `payload`，将其中的 **BepInEx 文件夹**合并到游戏根目录，覆盖 `KingdomAdvisor.dll`。不要把压缩包外层目录或 `payload` 目录放进游戏。
4. 启动游戏，F7 打开图鉴，F6 打开设置。原有配置会保留。

也可双击 `INSTALL.cmd`，自动识别 Steam 游戏库并安装，仅替换 Mod DLL。需 PowerShell 7；未安装时入口会给出安装链接。自动定位失败时输入游戏目录。受保护目录可能出现 UAC 请求。仅 Mod 安装成功不代表前置已修复。

```text
解压包/payload/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll
                       ↓ 合并到游戏根目录
Kingdom Two Crowns/
├─ KingdomTwoCrowns.exe
├─ winhttp.dll                         ← 已有前置
├─ doorstop_config.ini                 ← 已有前置
├─ dotnet/                             ← 已有前置
└─ BepInEx/
   ├─ core/                            ← 已有前置
   ├─ config/                          ← 保留配置
   ├─ interop/                         ← 前置自动生成
   └─ plugins/KingdomAdvisor/
      └─ KingdomAdvisor.dll            ← 本包文件
```

## 更新、卸载、回滚与日志

更新：退出游戏后覆盖同名 DLL。卸载本 Mod：退出游戏后移走 `BepInEx/plugins/KingdomAdvisor`，不卸载其他插件和前置。

脚本安装会生成 `游戏目录/.install-backups/KingdomAdvisor-日期-编号`。使用 PowerShell 7 回滚本次安装：

```powershell
pwsh -NoProfile -File .\install.ps1 -GamePath 'D:\SteamLibrary\steamapps\common\Kingdom Two Crowns' -Rollback 'D:\SteamLibrary\steamapps\common\Kingdom Two Crowns\.install-backups\KingdomAdvisor-日期-编号'
```

安装后的文件有变化时脚本会停止回滚，避免覆盖后续更新。请保留备份直到确认新版本正常。

故障反馈附 `BepInEx/LogOutput.log`，以及游戏版本、游戏来源、所用前置包。不要附 API Key、存档或账号信息。尚未单独核验所有其他 Mod 的组合兼容性。

## 操作和已知限制

启动游戏后，在 `BepInEx/LogOutput.log` 中查找 `Kingdom Advisor 0.6.21 loaded`，确认新版已加载。

按 F4 显示或隐藏 HUD，F6 打开设置，F7 打开图鉴。无限钱袋、传送和无限耐力默认关闭，游戏速度默认 1 倍。倒计时只表示昼夜切换时间。

法老之地内容映射已通过离线检查。部分 DLC 内容根据公开资料整理，未在本机逐项实测。目前未收到关于这部分内容的问题报告。神器战斗和双机联机的实测覆盖仍有限，此前报告的神器战斗闪退仍可能发生。
