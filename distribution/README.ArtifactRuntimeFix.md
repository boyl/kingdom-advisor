# 神器攻击闪退：Il2CppInterop 前置修正候选

`ArtifactRuntimeFix-preview.1`，2026-12-05，独立 GitHub Pre-release。配合[王国顾问 0.6.19-preview.2](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.19-preview.2)复测。本包仅替换一个前置文件，**尚未进行游戏实机验收，不能保证已经消除反馈用户的闪退。**

下载发布附件 `KingdomAdvisor-ArtifactRuntimeFix-preview.1.zip`；GitHub 自动生成的 **Source code** 压缩包不是安装包。本包不包含顾问 DLL；需要顾问时另取上述发布页的 `KingdomAdvisor-0.6.19-preview.2-ModOnly.zip`。

## 修正内容

在本机当前游戏二进制中确认：Il2CppInterop 1.5.3 的短签名把“读取字段默认值”的 Hook 放到了神器筛选攻击目标所用的排序插入函数。两者的原生参数签名不同，因此框架启动正常也可能在遇敌使用神器时崩溃。该模式与上游 [Il2CppInterop #284](https://github.com/BepInEx/Il2CppInterop/issues/284) 相符。

本候选优先匹配更精确的函数序言，保留原有六条签名、回退逻辑和其他方法。顾问 DLL 沿用 preview.2，未改技能、伤害、配置、存档或快捷键。真实二进制的选址回归、旧签名与其他方法不变检查已通过；反馈用户的具体前置和堆栈仍未知。

## 适用范围与前置

适用于本次核对的 Windows x64 游戏（Unity 6000.3.8f1）和原版 Il2CppInterop 1.5.3，包含王国顾问 [0.6.18 整合包](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.18) `KingdomAdvisor-0.6.18-Complete.zip` 中的该 Runtime。不是完整加载器，不能用于首次安装；已有前置保持原样，除了下面指定的单个 DLL。

先使用随包的只读兼容检查确认游戏和前置完全匹配。运行检查需要 [PowerShell 7](https://github.com/PowerShell/PowerShell/releases)；检查不会修改任何文件。其他构建、已有第三方 Runtime 修订或更新后的游戏不得直接覆盖。

## 安装与回退

1. 退出游戏。Steam → 游戏 → 管理 → 浏览本地文件，找到包含 `KingdomTwoCrowns.exe` 的目录。
2. 在解压目录打开 PowerShell 7，把下面路径换成实际游戏目录后运行：

   ```powershell
   pwsh -File ./check-artifact-runtime-compatibility.ps1 -GamePath 'D:/SteamLibrary/steamapps/common/Kingdom Two Crowns'
   ```

3. 仅当显示“兼容检查通过”时，把原 `BepInEx/core/Il2CppInterop.Runtime.dll` 备份到游戏目录之外，然后将本包的 `BepInEx` 文件夹合并到游戏根目录，只覆盖该 DLL。不要删除 `core`、`interop`、`cache` 或其他插件。
4. 再运行同一检查，应显示“已安装本次 Runtime 候选”。顾问仍应在加载日志中显示 `0.6.19-preview.2`；DLL 的程序集版本保持 1.5.3，**请用检查脚本或 SHA-256 区分新旧 Runtime**。
5. 使用原先触发闪退的神器、存档和敌群复测；若仍闪退，保留本次加载及崩溃日志。F6/F7 等顾问操作不变。

```text
游戏根目录/
├─ KingdomTwoCrowns.exe                  游戏原有文件
├─ winhttp.dll、doorstop_config.ini      原有加载器，保留
├─ dotnet/                              原有运行时，保留
└─ BepInEx/
   ├─ core/Il2CppInterop.Runtime.dll    本包唯一替换文件
   ├─ interop/                         保留
   ├─ config/                          保留
   └─ plugins/KingdomAdvisor/
      └─ KingdomAdvisor.dll            继续使用 preview.2
```

回退/卸载本候选：退出游戏，将备份的原 Runtime DLL 放回 `BepInEx/core/Il2CppInterop.Runtime.dll`，覆盖修正版。再运行兼容检查，应重新显示“兼容检查通过”，并对应下方原版哈希；然后正常启动游戏。顾问 DLL、其他前置、缓存、配置和存档均保持原样。不要直接删除共享 Runtime 文件，也不要将旧 DLL 备份留成 core 中的另一份 `.dll`。

如果检查提示“当前游戏版本尚未审核”或“前置不是本候选针对的原版”，停止覆盖，保留原文件；如果提示“已安装本次 Runtime 候选”，无需重复安装。请先完成备份，再复制文件。

## 文件校验和源码

- 原版 Runtime：`65AB051A681C2C1E52DF7596FF738BE401AAE72CFF882FF18241CF54A3EA38A4`。
- 修正 Runtime：`A677F206118A3AC591342B46AF172E0B0CA6A00EDD2468E94AB5A1840A1D6D14`。
- 已审核 GameAssembly：`9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9`。

本包是 boyl 的独立兼容修订，并非官方发布。Il2CppInterop 遵循 LGPL-3.0，随包 `licenses/Il2CppInterop-LGPL-3.0.txt` 包含 LGPL-3.0 与 GPL-3.0 全文。精确上游源码为 `dbda1cb353b0f4253345dc45136d170b9e50a5a0`，位于 `sources/Il2CppInterop-dbda1cb-source.zip`；本次修改日期为 2026-12-05。

`sources/` 同时提供补丁源代码和构建脚本；项目自有工具沿用 MIT，见 `licenses/KingdomAdvisor-MIT.txt`。修订的 Runtime 库保留原许可证。复构建需要 PowerShell 7 和原前置附带的 Mono.Cecil，命令如下；输出必须是新的独立路径，脚本不会替换已安装文件：

```powershell
pwsh -File ./sources/build-artifact-runtime-fix.ps1 -RuntimePath '原前置/Il2CppInterop.Runtime.dll' -GameAssemblyPath '游戏目录/GameAssembly.dll' -CecilPath '原前置/Mono.Cecil.dll' -OutputPath '新候选目录/Il2CppInterop.Runtime.dll'
```

不分发游戏程序集、Interop 缓存、用户配置或存档。补丁源码见 [artifact-runtime-fix-preview.1 标签](https://github.com/boyl/kingdom-advisor/tree/artifact-runtime-fix-preview.1)，确切提交见随包 BUILD.json；完整分析见发布附件 VALIDATION.md。
