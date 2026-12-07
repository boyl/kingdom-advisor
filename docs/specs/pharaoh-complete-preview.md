# 法老与神器修正完整预览包

状态：整合与安装/回滚测试通过，准备提交后重建并发布。2026-12-07 用户已授权整合并发布 GitHub 预览版。

## 目标与范围

以已发布且校验通过的 0.6.18 Complete 为前置来源，替换为已发布顾问 0.6.19-preview.2 与 ArtifactRuntimeFix-preview.1 Runtime，提供一个可下载安装、可整套回滚的完整包。包版本 `0.6.19-preview.2-complete.1`，顾问插件版本仍为 `0.6.19-preview.2`；不新增游戏功能，不改变两个已验证 DLL。

## 兼容约束

- 仅 Windows x64，安装前验证已审核 GameAssembly SHA-256；不匹配时在备份、提权或写入前停止。
- 首次安装不要求旧 Runtime 存在；升级备份并更换完整前置，避免混入旧 core。既有配置、其他插件及存档保持，旧 interop/cache 移入可回滚备份后重建。
- 复用现有安装器、CMD 薄入口和逐文件 SHA-256 清单；schema 1 新增可选 `gameAssemblySha256`，不影响旧清单。回滚不受该游戏哈希门禁限制，仍按原记录校验目标与备份。
- 来源包括 BepInEx #788、两项 Cpp2IL 修订、Il2CppInterop 1.5.3 签名修订；随包保留全部许可证、对应源码及修改说明。
- 不分发游戏程序集、生成的 interop/unity-libs、用户配置或存档；不在本机真实游戏目录执行安装。
- 首次启动仍需前置联网下载 Unity 库并生成 interop；无本轮启动、神器实机或联机验收，不宣称闪退已消除。

## 实施与验收

- [x] 三个已发布输入 ZIP 的 SHA-256 和内容清单核对。
- [x] 游戏版本预检失败回归先红后绿，兼容旧清单，回滚不被更新后的游戏阻断。
- [x] 包构建器限制两个运行文件替换，核对其余基包 payload 字节不变，生成来源、版本与文件清单。
- [x] 独立临时目录验证首次安装、旧版升级、配置/其他插件保留、完整回滚、损坏文件拒绝和失败恢复。
- [x] 使用真实发布 payload 验证安装/回滚和目标哈希；不运行游戏 EXE。
- [ ] 从已提交并推送的 HEAD 重建最终包，解包核验、上传 Pre-release、公开下载与 SHA-256 复核。

## 决策

完整包整套更换前置，不沿用独立 Runtime 补丁的“必须先有原版 Runtime”要求；兼容限制绑定游戏二进制和包内已验收制品。安装器不删除旧缓存，保存于本次备份。未来游戏更新需要重新静态审核，不能凭版本号推定兼容。真实 UAC 和游戏行为验收与临时目录脚本验证分开记录。

## 验证记录

- 三个输入为发布版 0.6.18 Complete、preview.2 ModOnly 和 ArtifactRuntimeFix-preview.1，ZIP SHA-256 分别为 `5CECB9E241B62E25D15BB012FBBEE31291C86E93010420D6E0EB120CD3D5AE5E`、`B134803F89ADA65E615AFC77E4F770E048D07FB24FA16AFDBF10B43730F239DC`、`4070BAF0D0A509EC2233073B734EFF8BA064FB03CB097F2DF29AEDA4243BC721`，均已核对远端附件摘要及本地文件。
- 原安装器对带错误游戏哈希的新清单仍执行安装，失败回归明确报 `FAIL: unreviewed game rejected before installation`；加入可选预检后，`distribution/test-installer.ps1` 的 45 项断言通过，包括旧清单、中文/空格路径、无写入拒绝、游戏更新后回滚、文件损坏、故障注入恢复和后续修改保护。
- `distribution/test-complete-preview.ps1` 使用真实包内负载，在新建的隔离目录中完成首次安装及回滚、旧版升级及精确回滚。229 个负载文件两次安装后逐项哈希一致；升级回滚恢复原有 237 个文件和准确文件清单；配置、其他插件及存档哨兵三项均保持。
- 安装器 SHA-256：`89F8BF46E92131CF3E3F8DCC74DAD4F17D5B26EA006A277415524FEE818567B5`；验收安装清单 SHA-256：`A83418C74AA7AF06D2711DD39B4A35529A38692C45D6CB0137CF12736E86CE26`。最终包要求二者与此相同；文档和 BUILD.json 的源码绑定变化不影响负载验收。
- PowerShell 7.6.6 官方 x64 MSI 下载资产已重新联网核对。新建/修改 PowerShell 文件语法及 git diff --check 通过。
- 没有运行游戏或前置 DLL，没有安装到真实游戏目录；本轮未触发 UAC，也未完成启动、神器战斗、分屏或联机验收。临时目录验收不等于实机验证。
- 最终提交、标签、ZIP 哈希、公开下载结果及最后发布任务记录见 GitHub Release 附件 VALIDATION.json / VALIDATION.md 与本地 published.json。
