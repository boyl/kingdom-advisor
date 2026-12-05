# 神器战斗闪退盲修复

状态：盲修复与自动验证完成，已获准发布 GitHub 预览版，等待实机反馈。2026-12-05 用户确认反馈版本为 0.6.19-preview.1，要求定位、检索相似问题并检查全部神器；允许盲修复。

## 事实和边界
- 基线 `4501c6f41ccb2471bcb165c258036e7b4e369316`，工作树干净。
- 用户未提供崩溃堆栈、具体神器或移除 Mod 对照；不能宣称已证明用户闪退的唯一根因。
- 本机游戏已在 12 月 5 日更新；本机运行日志仍是 11 月 20 日的 0.6.18，不作为本次崩溃证据。不启动游戏，不安装候选，不修改前置或存档。
- 先交付 0.6.19-preview.2 本地盲修复包，随后用户明确要求发布该预览版；保持图鉴、输入、配置、伤害及技能机制。

## 相似问题与假设
1. [Kingdom Enhanced #16](https://github.com/Zaykus/KingdomEnhanced/issues/16) 与 [v0.6.4-alpha 修复说明](https://github.com/Zaykus/KingdomEnhanced/releases/tag/v0.6.4-alpha)：同游戏在 Component.get_gameObject 读到已销毁对象标记后发生 0xC0000005；原作者以 dump 定位到 m_CachedPtr 的 0x200000001 标签，并清理缓存。本项目是托管 interop，不能直接等同原生 C++ 插件，但动态对象访问模式相似。
2. [Il2CppInterop #284](https://github.com/BepInEx/Il2CppInterop/issues/284)：签名错配可在框架已加载后、第一次调用某函数时崩溃。无用户堆栈或其前置版本，不能把本案归为该问题；不盲目替换框架或硬编码 Hook 地址。
3. 当前顾问的客户端敌人缓存、设施缓存只用 Unity 隐式 bool 过滤，随后读 gameObject/transform；这不能单独证明 m_CachedPtr 是可解引用指针。战斗中回收对象是合理风险假设。
4. 当前显示还调用 Player.equippedItemOfPower（原生泛型组件查找）及 SteedAbility.IsAbilityReady（读取 _steed）。修改为受保护的非泛型组件查询和能力持有者验证，保留真实就绪逻辑。
5. [Unity 6000.3 官方 Object 源码](https://github.com/Unity-Technologies/UnityCsReference/blob/6000.3/Runtime/Export/Scripting/UnityEngineObject.bindings.cs) 的 IsNativeObjectAlive 在缓存指针非零时返回 true，支持“隐式 bool 不是指针有效性证明”的判断；该分支源码不能代替当前游戏二进制或用户崩溃堆栈。

## 方案
- 新增小型 NativeObjectAccess，只通过 interop 暴露的 m_CachedPtr 读取字段，拒绝空值、已知标记、不对齐及 x64 用户地址范围之外的值。不得硬编码对象偏移、探测任意内存或声称指针形状检查证明内存安全。
- GameObject/活动检查、敌人、角色、能力和设施入口共享该边界；缓存消费时重验，移除无效客户端敌人。
- 新增 NativeCombatReader：检查坐骑、能力及其持有者；神器只读已验证 ItemBasedRulerAbility.CurrentItemType，不访问具体神器实体或改变攻击。
- 对 12 件神器、None、未来未知类型、组件销毁与换装、攻击后敌人回收作独立回归。模拟中的危险 getter 会抛错，用来证明无效对象在调用前被拒绝。
- 不用 catch(Exception) 冒充能兜住原生访问违规，不新增任务/战斗 Hook。

## 任务与验收
- [x] 检索一手相似问题、检查现有代码及当前游戏静态元数据。
- [x] 先建立失败回归，覆盖标记指针及实际消费路径。
- [x] 实现共有访问边界、神器读取与动态缓存过滤。
- [x] 新旧接口构建、相邻回归、API 调用审计。
- [x] 交付包清单、哈希及解包校验。
- [x] 文档列明假设、功能影响、已验证和未验证项。
- [ ] 用户同存档/同神器实测及去除 Mod 对照（本轮未执行，不作为自动通过项）。

## 验证记录
- 新版 dump.cs 可离线导出；Dumper 的 dummy 生成因 AndroidManager 属性问题失败，不把该步骤记为通过。随后以此前已修订的 Cpp2IL 属性解析器成功离线生成今天游戏的 dummy 和 interop，未运行加载器、未修改游戏目录。
- 红灯：以旧实现的 Unity 隐式 bool 判定运行生命周期测试，非零销毁标签触发 `invalid pointer accepted`；修复后通过。文件缺失或编译错误不计入有效失败回归。
- 49/49 组回归脚本通过（排除需要真实运行证据的 test-population-evidence.ps1）。新增 test-native-lifetime.ps1 共 123 项检查，执行实际 NativeCombatReader、NativeObjectAccess 和提取的 ReadEnemyDetails 方法，覆盖标签、空对象、停用回收对象、能力持有者销毁、主机/客户端缓存过滤。
- 所有神器的共用类型读取覆盖下表的 12 值，以及 None 和未来未知值 99；敌人缓存回归在 12 值和 None 下执行主机/客户端路径。这些是模拟共用读取路径，不是执行 12 件神器各自的游戏技能。
- 新版专项 3/3 通过：法老内容映射；59 种设施组件及继承/场景生命周期；50 种 Payable 与 32 项 owner 静态契约。测试须各自启动 pwsh，连续在同一进程 Add-Type 会造成测试类型重名；已在独立进程完成验证。
- 旧版已安装 interop 与今天离线生成的新版 interop 均编译通过；DLL 字节一致，SHA-256 为 `6F2EEB436D193E02AB4EE5D3A607E8F6BB7B9F1B629F191E435CEC54D5306F2E`。
- API 审计通过（193 个去重游戏 API 调用）；候选 DLL 不再调用 Player.get_equippedItemOfPower、get_IsManualAttackActivable、get_IsSpitActivable 或 ItemBasedRulerAbility.get_CurrentItem。
- 新版 Assembly-CSharp.dll 引用 SHA-256：`F8C9EC0E5B80FAABEACA97F4D930466B3FA8AF924C634243BC7C0B9C51961EC5`；只作为本机静态证据，不分发游戏程序集。
- 包清单严格为 DLL、README.md、LICENSE、BUILD.json 共 4 个文件；候选 DLL 的版本常量为 0.6.19-preview.2，解包哈希与构建产物一致。源码增量补丁相对基线提交生成，git apply --check --reverse 通过；不含游戏程序集和前置。
- 初次本地候选 ZIP SHA-256：`6F5AB07968AFEF425D1C817CA7161DDF09EA3D661E78BE161A4C44975D42E78A`；初次源码补丁 SHA-256：`1808AECCCFE0BD19303750532492C69BE03F59BF868F885E5315A837147D0B7C`。GitHub 发布包更新 README 和 BUILD.json 的提交来源，DLL 保持同一已验证哈希；最终归档哈希见发布附件 SHA256SUMS.txt。

## 全部神器范围

名称与数值从 12 月 5 日游戏生成的元数据核对；Total=13 是哨兵，不是神器。

| 主题 | 神器枚举与数值 | 本次验证 |
| --- | --- | --- |
| 北欧 | ThorItem=1、HelItem=2、HeimdalItem=3、LokiItem=4 | 共用持有者类型读取、持有者销毁、战斗后敌人缓存回收模拟 |
| 奥林匹斯 | HephaestusHammer=5、HermesStaff=6、ArtemisBow=7、MedusaShield=8 | 同上 |
| 法老 | StaffOfRa=9、BookOfTheDead=10、FlailOfAnubus=11、ScepterOfKhonsu=12 | 同上 |

## 可见变化和剩余限制

- 避开 Player 的两个附加攻击条件 getter；面板不再显示其“攻击可用／特殊能力可用”提示。保留已有神器名称映射、坐骑状态和坐骑能力真实就绪/冷却信息。未新增其他主题的神器名称映射。
- 已销毁或停用的对象会从当前快照跳过；客户端敌人缓存每次消费时移除这些对象。诊断证据新增 rejectedNativeHandles 计数，计数不是崩溃次数。
- 未改伤害、技能执行、攻击输入和存档，也未新增攻击/受伤 Hook。已有输入、投币和背包 Hook 保持原有实现。
- 没有用户 dump、移除 Mod 对照、12 件神器逐件实机、分屏或真实联机验证。尚不能证明本次修复消除了用户所报闪退，也不覆盖框架签名错配或游戏本身的崩溃。
- 指针范围及对齐检查只拒绝已知危险形状，不能保证所有悬空指针可被识别，也不能用托管异常捕获兜住原生访问违规。
- 初次交付是基线提交上的工作树候选。发布时将修复提交到 preview/pharaoh-0.6.19，绑定 v0.6.19-preview.2 标签；以 GitHub Release、远端 SHA 和附件校验记录确认发布完成。仅发布预览版，不替换正式版，不安装到本机游戏。
