# 解析器补丁复现 / Reproducing parser modifications

普通用户只需运行 INSTALL.cmd，不必执行此页步骤。

Users only need INSTALL.cmd; these steps are for reproducing the modifications.

1. 下载并解压原始官方包 / Download and extract:
   https://builds.bepinex.dev/projects/bepinex_be/788/BepInEx-Unity.IL2CPP-win-x64-6.0.0-be.788%2B5b766a3.zip
2. 原 ZIP SHA256 / Original ZIP hash:
   `F4CC496BD098A0DF4164B81E3737297707F13A47C2478DBA2F60EEFAB784817A`
3. 将解压目录命名为 `bepinex-788-official` 并放在补丁脚本同目录，即 `sources/bepinex-788-official/BepInEx/core`。使用 PowerShell 7.6 执行：

```powershell
pwsh -NoProfile -File .\sources\patch-788-stage.ps1
```

Output is `sources/bepinex-788-patched/core`; it must not already exist. The script verifies exact original hashes, modifies a staging copy using Mono.Cecil, and never modifies the game installation. No separate .NET SDK is required. The patch is MIT-licensed as stated in the accompanying license.

输出为 `sources/bepinex-788-patched/core`，该目录必须尚不存在。脚本核对原 DLL 哈希，在暂存副本使用 Mono.Cecil 修改，不访问游戏安装目录。无需另装 .NET SDK。

修补后 / Patched hashes:

- LibCpp2IL.dll: `E4A458D6144993336DEE769A66968EC4004B86AED2E22221C1B6B2A38CE7D421`
- Cpp2IL.Core.dll: `2A6C78F3F8987DF17EAB19192AF1F0E19C41D3F0E274BF2F89AC2114426DF502`

上游代码 / Upstream code: Cpp2IL commit `558ddd98642010897d54316b51fbaa7889fda093`，Il2CppInterop `dbda1cb353b0f4253345dc45136d170b9e50a5a0`，BepInEx `5b766a3b7f6c164d4798924a93f3acf4db769d06`。随包源码 ZIP 保留原始代码及构建文件；Cpp2IL 源码包仅排除 TestFiles 中非代码的 Unity 测试二进制。

## 完整预览包中的 Runtime 修正

在完成上面的两个解析器修正后，使用官方原版 #788 的 `Il2CppInterop.Runtime.dll` 和本机已审核游戏的 GameAssembly，只向一个新的暂存目录生成候选：

```powershell
pwsh -NoProfile -File ./sources/runtime-fix/build-artifact-runtime-fix.ps1 -RuntimePath './sources/bepinex-788-official/BepInEx/core/Il2CppInterop.Runtime.dll' -GameAssemblyPath '游戏目录/GameAssembly.dll' -CecilPath './sources/bepinex-788-official/BepInEx/core/Mono.Cecil.dll' -OutputPath '已存在的新暂存目录/Il2CppInterop.Runtime.dll'
```

该脚本核对原版 Runtime 和游戏哈希；拒绝未知输入或已存在输出，不修改真实安装。输出 Runtime SHA-256 必须为 `A677F206118A3AC591342B46AF172E0B0CA6A00EDD2468E94AB5A1840A1D6D14`。完整修改后的上游方法源码为 `sources/runtime-fix/Class_GetFieldDefaultValue_Hook.modified.cs`；原始源码在 `sources/Il2CppInterop-1.5.3-source.zip`，提交为 `dbda1cb353b0f4253345dc45136d170b9e50a5a0`。

完整包的可重复打包入口是源码标签 `v0.6.19-preview.2-complete.1` 中的 `distribution/build-complete-preview.ps1`。它接受已发布 0.6.18 Complete、preview.2 ModOnly、ArtifactRuntimeFix-preview.1 三个 ZIP，逐一核对固定 SHA-256；只允许替换两个指定运行文件。重建时需要 PowerShell 7 和 Git，最终分发内容、清单、安装器及文档绑定构建 HEAD。

顾问源码构建方式见同一标签的 `build.ps1`；所需游戏引用只在用户自己的安装中读取，不随包分发。运行 DLL 不变不代表实机验收完成，预览限制仍然适用。