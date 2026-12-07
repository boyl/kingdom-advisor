# 王国顾问完整预览包：preview.2 + 神器前置修正

包版本 `0.6.19-preview.2-complete.1`，2026-12-07。游戏内顾问版本仍为 **0.6.19-preview.2**。已整合神器攻击 Runtime 修正，**无需另外下载或覆盖独立前置修正包**。

包含 BepInEx 6.0.0-be.788、Il2CppInterop 1.5.3 的神器攻击签名修正、既有两项 Cpp2IL 属性解析修复、.NET 6.0.7、Doorstop 和顾问 preview.2。属于项目兼容修订，不是官方原版前置。

**这是盲适配预览包。** 安装、回滚、文件一致性和静态回归已验证；新版游戏首次启动、神器实际战斗、分屏及联机尚未验收，不能保证消除所有闪退。适用 Windows x64、此次核对的 Unity 6000.3.8f1 游戏二进制；安装器会自动核对游戏哈希，不匹配就停止且不写入文件。

## 下载与准备

1. 下载发布附件 **KingdomAdvisor-0.6.19-preview.2-Complete.zip**。不要下载 GitHub 自动生成的 Source code 作为安装包。
2. 先安装 **PowerShell 7**：[微软官方 Windows x64 MSI 直达下载（7.6.6）](https://github.com/PowerShell/PowerShell/releases/download/v7.6.6/PowerShell-7.6.6-win-x64.msi)，入口已于 2026-12-07 核对。保留“Add PowerShell to Path”选项；备用入口为 [7.6.6 官方发布页](https://github.com/PowerShell/PowerShell/releases/tag/v7.6.6)及[微软安装指南](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows)。Windows 自带 PowerShell 5.1 不适用，Windows Terminal 不等于已安装 PowerShell 7。
3. 将整个 ZIP 解压到一个普通文件夹。不要在 ZIP 内运行，也不要先把 `payload` 手动复制到游戏目录。

首次安装和已有前置升级都使用同一入口。升级会备份并更换整套前置；其他插件文件会保留，但所有插件组合尚未实测。

## 安装或升级

1. 保存并退出游戏。
2. 双击解压目录中的 **INSTALL.cmd**。它只负责找到并启动 PowerShell 7；安装逻辑和中文提示在 install.ps1 中。
3. 安装器会自动查找 Steam 游戏目录。若提示输入目录，选择 Steam → 游戏 → 管理 → 浏览本地文件打开的、直接包含 `KingdomTwoCrowns.exe` 的目录。需要写入 Program Files 时会请求 UAC；取消不会算安装成功。
4. 等待显示 **“安装成功，SHA256 校验通过”**，记下随后显示的备份目录。找不到 PowerShell 7 时，安装它后重新打开 INSTALL.cmd。
5. 正常启动游戏。首次启动仍需联网下载 Unity 基础库并重新生成 interop，可能需要数分钟；本包不包含游戏派生缓存。启动日志 `BepInEx/LogOutput.log` 应显示 `Kingdom Advisor 0.6.19-preview.2 loaded`。F6 打开设置，F7 打开图鉴。

安装器会把原 `BepInEx/core`、`dotnet`、`BepInEx/interop`、`BepInEx/cache` 移入本次备份，核对备份后更换前置并生成新的缓存。根目录加载器和顾问 DLL 同样备份后替换。**原配置、其他插件、游戏文件和存档保留。** 安装失败时尝试自动恢复；若恢复失败会明确报错并给出备份位置，不要删除该备份。

如果提示游戏版本不在已核对范围，停止安装，等待对应版本更新；不要修改清单或手动绕过检查。此包的整套安装不需要旧 Runtime 存在，也无需运行独立修正包的兼容检查。

```text
解压目录/
├─ INSTALL.cmd                         双击入口
├─ install.ps1 / manifest.json          安装器与文件校验清单
├─ README.md / BUILD.json               说明和源码提交来源
├─ licenses/ / sources/                 许可证及源码，不安装进游戏
└─ payload/                            由安装器使用，不整层复制
   ├─ winhttp.dll / doorstop_config.ini
   ├─ dotnet/
   └─ BepInEx/
      ├─ core/                         已包含三项前置修正
      └─ plugins/KingdomAdvisor/KingdomAdvisor.dll
```

安装后游戏根目录中的 `KingdomTwoCrowns.exe`、`KingdomTwoCrowns_Data` 保持原有文件；前置位于根目录和 `BepInEx/core`，顾问位于 `BepInEx/plugins/KingdomAdvisor`，备份位于 `.install-backups/KingdomAdvisor-日期-编号`。原配置在 `BepInEx/config`，其他插件在 `BepInEx/plugins`，均保留。

## 回退与卸载

退出游戏，在解压目录打开 PowerShell 7，把以下两处路径替换为实际游戏目录和本次安装打印的备份目录：

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ./install.ps1 -GamePath 'D:/SteamLibrary/steamapps/common/Kingdom Two Crowns' -Rollback 'D:/SteamLibrary/steamapps/common/Kingdom Two Crowns/.install-backups/KingdomAdvisor-日期-编号'
```

回滚会恢复安装前的前置、缓存、加载器和顾问；首次安装则撤回本次新加的文件。测试期间的新目录会移入备份的 `after`，不删除存档。即使游戏后来更新，仍可按记录回滚本包。若相关安装文件已被后续 Mod 或更新改动，回滚会停止，防止覆盖新版本；此时保留备份和报错，不要删除共享前置。

只卸载顾问：退出游戏后移走 `BepInEx/plugins/KingdomAdvisor`。要撤销整个完整包，使用上面的回滚命令；不要直接删除其他插件依赖的 core 或 dotnet。

## 校验、源码和已知限制

- 顾问 DLL SHA-256：`6F2EEB436D193E02AB4EE5D3A607E8F6BB7B9F1B629F191E435CEC54D5306F2E`。
- 修正 Runtime SHA-256：`A677F206118A3AC591342B46AF172E0B0CA6A00EDD2468E94AB5A1840A1D6D14`。程序集版本仍为 1.5.3；用哈希区分原版与修正版。
- 已审核 GameAssembly SHA-256：`9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9`。

二者与已发布的 [顾问 preview.2](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.19-preview.2)和[独立前置修正](https://github.com/boyl/kingdom-advisor/releases/tag/artifact-runtime-fix-preview.1)字节一致。包版本用于区分整合发行，不代表新增实机验收。

MIT 项目许可证见 LICENSE；第三方许可证与修改说明见 THIRD-PARTY-NOTICES.md 和 licenses/，对应源码及补丁工具见 sources/；复现方式见 REPRODUCE.md。源码标签为 `v0.6.19-preview.2-complete.1`，确切提交见 BUILD.json。

若仍闪退，请保存本次 `BepInEx/LogOutput.log` 与游戏崩溃日志，说明完整包版本、神器名称和发生阶段。不要用旧日志代替这次加载与崩溃记录。
