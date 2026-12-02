# 法老之地盲适配

状态：盲适配代码与候选包完成；实机验收待执行。2026-12-02 用户授权盲适配及只读静态分析，随后明确授权发布为 GitHub 预览包。版本 `0.6.19-preview.1`；未安装、未做实机验收。

## 目标与范围
- 以公开官方资料及当前游戏静态事实补齐法老 DLC 的身份、图鉴、地图与附近说明。
- 只读分析游戏；不启动游戏、不修改游戏安装、配置或存档。首轮未提交或发布；后续授权允许提交源码并发布 GitHub 预览版。
- 交付可追溯候选包；自动测试和静态验证不替代 DLC 实机或用户验收。

## 兼容约定
- 基线 main / 20afe206ea36232a25d21fdf922a8109701e9102 / 0.6.18，工作树干净。
- 保留插件标识、配置键、默认值、快捷键、存档与旧图鉴条目键。
- 沿用既有 MVC：纯模型维护语义，原生适配器只读事实，既有视图展示。
- 不编造费用、任务完成条件、神器数值或分支后果；未知身份明确保留。
- 不依靠旧 interop 缓存认定新游戏可加载；分别记录引用与游戏主体版本证据。

## 方案
- 先对比当前静态资源、元数据与原有映射，记录真实新增身份及受影响接口。
- 用精确身份映射补齐内容，新增分支在对应原生类型存在时才启用。
- 更新中英文本、身份图标与地点关联；复用原生费用、锁定及升级状态。
- 对受影响行为建立失败回归，再实现；对新旧身份、未知值及名称冲突作独立预期测试。

## 任务与验收
- [x] 当前游戏静态输入哈希、类型/资源差异及公开资料记录。
- [x] 明确适配清单和证据不足项；不凭名称推断精确业务行为。
- [x] 失败回归、内容和读取路径实现。
- [x] 中英图鉴、图标、地点联动及旧主题回归。
- [x] 构建、原生 API 静态审计与候选包哈希核验。
- [x] 交付说明明确盲适配、构建依据、安装方式及未验证范围。
- [ ] DLC 实机、首次 interop 生成、真实双机联机（本轮不执行，保留待验收）。

## 证据与风险
- 官方来源：https://steamcommunity.com/app/701160/announcements/ （11 月 25 日坐骑、神器和旗帜日志；12 月 1 日上线公告）。
- 官方商店：https://store.steampowered.com/app/4742120/Kingdom_Two_Crowns_Pharaoh_Lands/
- 本机 GameAssembly.dll 修改于 12 月 2 日；现有 interop/Assembly-CSharp.dll 修改于 11 月 10 日，后者不能作为新 DLC 类型全集。

## 验证记录
- 2026-12-02：PowerShell 7.6.4；仓库 Owner 为交互式用户 lw；origin 与公开项目一致；无已有未提交改动。

## 最终实现及证据

新增 29 条，图鉴总计 174 条；沿用原有展示和搜索流程，不新增交互页面。

| 内容 | 静态身份及处理 |
|---|---|
| 7 种坐骑 | `Camel=39`、`Crocodile=40`、`LargeBlackCat=41`、`Scarab=42`、`Scorpion=43`、`ChariotEgypt=44`、`SkeletonHorse=45`。按真实枚举识别本体及解锁点，面板显示本地化名称。 |
| 4 件神器 | `StaffOfRa=9`、`BookOfTheDead=10`、`FlailOfAnubus=11`、`ScepterOfKhonsu=12`。保留游戏枚举的 Anubus 拼写；从 `ItemOfPowerReward._rewardType`、`Player.equippedItemOfPower` 读取，不用复用的旧神器组件猜身份。 |
| 标枪兵及商店 | 可选 `JavelinThrower` 同本体组件；主机要求角色启用，客户端允许 AI 禁用；先于平民分类。`ShopTag.type` 的 `JavelinShop=16` 和 `ShopArtisan=15` 对应标枪商店、工匠小屋。 |
| 隐士及雕像 | `Hermit.HermitType.Demolisher=7`、`Statue.Deity.Javelin=6`。 |
| 13 类任务设施 | 14 个新增组件（巴塔已建/未建合并一类）：`AnubisStatue`、`ApeshCave`、`BataPillar`、`BataUnbuiltPillar`、`DuatKeyPayable`、`DuatKeyPuzzleController`、`DuatStone`、`SphinxPlinth`、`SphinxPuzzleController`、`OsirisIsisAltar`、`RaSiteUpdateLandData`、`PageOfTheDeadPickup`、`PillarOfTheDead`、`SobekAlter`。 |
| 旗帜 | 保留真实 `PayableBorderBanner` 身份，仅在 `BiomeHolder.Biomes.Egypt=6` 时切换说明。`EgyptHeraldCharacter` 是独立旗手角色，未列入设施扫描，避免冒充旗帜或重复标点。 |
| 环境及敌人 | 埃及主题不沿用普通冬季停耕建议；新增 `EnemyType.Lurker=14` 显示“树上潜伏者”。货币、季节、锁定原因枚举未变。 |

新增可选组件只在当前游戏程序集存在相应类型时注册。旧版 45 类设施扫描保持，新版为 59 类。对已核实的索贝克未建祭坛 v1/v2/v3、埃及面包塔/火塔、工匠小屋等使用完整预制体名；新条目不参与宽泛名称子串匹配。

连续投币生产逻辑不变。新 `AnubisStatue : Payable` 不进入普通商店/升级分支；`BataBull`、`DuatKeyPayable`、`PillarOfTheDead`、`PlayerCargoCollector`、`SphinxPlinth` 不属于允许的 FireTower/Shipyard owner。新增测试确认其拒绝边界，不声明已验证任务后果。

静态资源扫描覆盖游戏 `.assets` 文件与 level0–6，共 31,657 个带脚本的 GameObject，读取错误 0。资源仅在临时工作目录分析，不随候选包分发。

## 输入和产物标识

游戏 Unity `6000.3.8f1`，IL2CPP 元数据版本 `39`。使用已安装的修订 #788 解析器，在独立目录离线生成 dummy 与 interop，并使用官方 `6000.3.8` Unity 引用库。没有启动游戏。生成成功只证明静态解析链可运行，不证明加载器和运行时 Hook 兼容。

| 文件 | SHA-256 |
|---|---|
| 当前 GameAssembly.dll | `BB291237B64E5CF51B4CD9B3BD800939BA47240E8C677FB719CE9677CE0E4C90` |
| 当前 global-metadata.dat | `D6CFDE23D81791413397B223F081CB472BE07DC304B84756DDBF05ECCF217C47` |
| 安装目录中的旧 interop/Assembly-CSharp.dll | `E8898D0EE535732B23B5A7EF1DED39282E32718C73863555D4E67A82AE3B52D9` |
| 离线生成的新 interop/Assembly-CSharp.dll | `E3133A20178DCA13BD935C04B4CD8B08026F5B97BA547BD166CAE99A77F1E0D8` |
| 修订 Cpp2IL.Core.dll | `2A6C78F3F8987DF17EAB19192AF1F0E19C41D3F0E274BF2F89AC2114426DF502` |
| 修订 LibCpp2IL.dll | `E4A458D6144993336DEE769A66968EC4004B86AED2E22221C1B6B2A38CE7D421` |
| 候选 KingdomAdvisor.dll | `05404F349B5D143134039865352A77B9FAEB122E576F31720DDED181A7393491` |

源码基于上述基线，预览版通过独立分支及标签 `v0.6.19-preview.1` 发布。提交后重新构建并核对同一 DLL 哈希；最终提交及附件校验见 Release 随附清单。

## 自动验证结果

- 先建立新内容回归，首次在骷髅马身份处失败；补齐实现后通过。枚举复核发现 `ShopArtisan` 后另加失败断言，再完成映射。
- 根目录 47 个 `test-*.ps1` 自动测试脚本及基础 `test.ps1` 共 48 个全部通过，涵盖既有地图、输入、HUD、人口、时钟、内容、本地化和连续购买。涉及本次变更的脚本在最终修改后重跑；真实运行时证据测试 `test-population-evidence.ps1` 无新实机输入，未执行。安装器没有改动或执行。
- 新版专项：`test-pharaoh-content.ps1 -NativeAssembly <新程序集>` 覆盖全部 46 个非哨兵坐骑枚举与新增身份；`test-structure-reader.ps1 -NativeAssembly <新程序集>` 验证 59 类注册、缺失可选类型、主机/客户端标枪判定及设施发现。
- 连续购买原生类型检查：旧版 `49 Payable / 27 owner` 通过；新版加 `-Variant Pharaoh -AssemblyPath <新程序集>` 后 `50 / 32` 通过。新增六类的原始差异先触发失败，再按拒绝策略审查；未来未审核类型仍失败。
- 使用默认旧 interop 和 `build.ps1 -InteropPath <离线新interop目录>` 分别构建均通过；两个确定性 DLL 的 SHA-256 相同。预发布版本字符串能由当前 `BepInPlugin` 解析。
- `audit.ps1` 通过：194 个唯一游戏 API 调用，未扩展游戏写入边界。`git diff --check` 通过。
- 模拟布局/像素图案检查通过，不代表游戏内字体、低分辨率截图或动态地图性能已验收。

## 留待实机验证

1. 当前补丁首次生成及冷启动，确认日志加载 `0.6.19-preview.1`；检查 Hook、字体和输入。
2. DLC 图鉴、实际任务设施及费用、锁定、升级和携带状态；多岛切换与旧主题回归。
3. 标枪兵招募、职业替换、真实双机客户端、分屏及重连。
4. 神器与坐骑具体组合、精确增益、任务分支、最终奖励及工匠商品用途。本轮没有据静态类型猜测这些规则。
5. 帧耗时与地图密集区域，尤其新增设施扫描；游戏内长按购买只应保留原有边界。

上述项目未通过前，该包为盲适配预览版，不宣称完整 DLC 验收或正式发布。

## 预览发布授权与门禁

2026-12-02 用户明确要求发布到 GitHub 作为预览包。使用独立预览分支，GitHub Release 标记 prerelease，保留 0.6.18 正式版的 latest 状态。此授权允许发布上述未完成实机验收的预览候选；不沿用或修改旧版 release-acceptance.json 的实机通过结论，不宣称正式发布门禁已通过。未启动游戏或安装候选。
