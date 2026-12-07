# 第三方组件与修改声明 / Third-party components and modification notice

本整合包是兼容分发，不是 BepInEx 官方发布包。各组件保留各自许可证，不改变其原有版权与修改权利。

This is a compatibility distribution, not an official BepInEx release. Components retain their individual licenses, copyright and modification rights.

|组件 / Component|来源 / Source|许可证文件 / License|
|---|---|---|
|BepInEx #788|BepInEx/BepInEx commit 5b766a3b7f6c164d4798924a93f3acf4db769d06|BepInEx-LGPL-2.1.txt|
|Il2CppInterop 1.5.3|BepInEx/Il2CppInterop commit dbda1cb353b0f4253345dc45136d170b9e50a5a0|Il2CppInterop.txt|
|Cpp2IL / LibCpp2IL / StableNameDotNet / WasmDisassembler|SamboyCoding/Cpp2IL commit 558ddd98642010897d54316b51fbaa7889fda093|Cpp2IL-MIT.txt|
|UnityDoorstop 4.5.0|NeighTools/UnityDoorstop tag v4.5.0|UnityDoorstop.txt|
|.NET runtime 6.0.7|dotnet/runtime tag v6.0.7|dotnet-LICENSE.txt、dotnet-THIRD-PARTY-NOTICES.txt|
|Harmony|pardeike/Harmony|Harmony-MIT.txt|
|MonoMod|MonoMod/MonoMod|MonoMod-MIT.txt|
|Mono.Cecil|jbevain/cecil|Mono.Cecil-MIT.txt|
|AsmResolver|Washi1337/AsmResolver|AsmResolver-MIT.txt|
|AssetRipper.Primitives / CIL|AssetRipper/AssetRipper.Primitives、AssetRipper/AssetRipper.CIL|AssetRipper.Primitives-MIT.txt、uTinyRipper-MIT.txt、AssetRipper.CIL-MIT.txt|
|Iced|icedland/iced|Iced-MIT.txt|
|Dobby|BepInEx/Dobby release 1.0.5|Dobby-Apache-2.0.txt|
|Capstone / .NET binding|capstone-engine/capstone、9ee1/Capstone.NET|Capstone.txt、Gee.External.Capstone.txt|
|Disarm|SamboyCoding/Disarm|Disarm.txt|
|SemanticVersioning|adamreeve/semver.net|SemanticVersioning.txt|

许可证全文在 `licenses/`。BepInEx、Il2CppInterop、UnityDoorstop 的对应源码随包置于 `sources/`；Cpp2IL 的代码源码也包含在内，仅排除了上游 TestFiles 中的 Unity 测试二进制。源码包不安装进游戏。依赖可由对应项目的构建配置获取。该包不分发游戏程序集、Unity 基础库、用户配置或存档。

License texts are in `licenses/`. Corresponding BepInEx, Il2CppInterop and UnityDoorstop source archives are in `sources/`, alongside Cpp2IL code (upstream Unity binary fixtures in TestFiles excluded). Build dependencies are identified by upstream projects. Source archives are not installed into the game. No game-derived assemblies, Unity libraries, user configuration or saves are distributed.

## 完整预览包修改声明（2026-12-07）

本包包含三项对官方 #788 前置的兼容修改：

- `LibCpp2IL.dll` 与 `Cpp2IL.Core.dll`：保留 0.6.18 整合包已有的属性解析修复，处理缺失 setter、空参数、无可解析类型及关联自定义属性。补丁源码为 `sources/patch-788-stage.ps1`。
- `Il2CppInterop.Runtime.dll`：保留 ArtifactRuntimeFix-preview.1 已发布的字段默认值函数签名修正，优先匹配完整 imm32 序言，避免误挂钩到攻击目标排序 Insert。其余六条签名、回退和其他方法不变。该修订库继续遵循 LGPL-3.0；`licenses/Il2CppInterop.txt` 同时包含 LGPL-3.0 和 GPL-3.0 全文。补丁工具和修改后的对应源码在 `sources/runtime-fix/`。

其余 core、dotnet 和根目录加载器来自已经发布并校验的 0.6.18 Complete 包，字节不变。王国顾问 DLL 来自 0.6.19-preview.2，使用项目 MIT 许可证，见根目录 LICENSE。项目自有安装器、离线补丁工具遵循 MIT；不会将 MIT 改用于第三方库。

基包与两个替换文件的来源、SHA-256 和本次源码提交记录在 BUILD.json。三项前置修改均已明确标记，不能把本包称为官方原版。该预览包没有新增实机启动或战斗验收。