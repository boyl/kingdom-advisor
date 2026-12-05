# 王国顾问：神器战斗闪退盲修复预览

版本：`0.6.19-preview.2`，2026-12-05。本包仅含 Mod，用于替换 `0.6.19-preview.1`，作为 GitHub Pre-release 提供。**尚未实机确认消除闪退，请按预览版使用。**

## 本次调整

- 读取敌人、角色、神器持有者、坐骑能力和设施时增加对象有效性过滤，减少战斗中对象销毁或回收后继续访问的风险。
- 客户端每次读取敌人缓存时清理已销毁或停用对象；神器名称仅读取已验证持有者的类型。
- 移除面板“攻击可用／特殊能力可用”两条附加提示，保留坐骑能力就绪/冷却和已有神器名称显示。
- 保留 preview.1 的法老内容、快捷键、配置与功能默认值。未修改游戏攻击、伤害或存档。

## 前置和验证范围

需要 Windows x64 版《Kingdom Two Crowns》及可工作的 **BepInEx 6 Unity IL2CPP** 前置。框架已正常工作的用户保持现有前置，仅替换 DLL；本包不包含加载器、游戏程序集或 interop 缓存。

首次安装前请阅读 [0.6.18 整合包安装文档](https://github.com/boyl/kingdom-advisor/blob/v0.6.18/distribution/README.Complete.md)；项目修订前置来自 [0.6.18 发布页](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.18) 的 `KingdomAdvisor-0.6.18-Complete.zip`。该前置不能等同于官方原版 #788，本轮没有重新实机验收前置。

核对了 Unity `6000.3.8f1` / 元数据 `39` 的全部 12 件神器类型。49 组回归脚本、3 项新版专项检查和新旧接口构建通过，其中 123 项检查覆盖共用状态读取与对象回收模拟。**这些检查没有执行游戏内 12 件神器各自的技能，不能替代实机战斗、分屏或联机验收。**

## 升级安装

1. 保存并退出游戏。在 Steam → 游戏 → 管理 → 浏览本地文件，找到包含 `KingdomTwoCrowns.exe` 的游戏根目录。
2. 将原 `BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll` 备份到游戏目录之外，同时备份 `BepInEx/config/local.kingdom.advisor.cfg`。
3. 解压本包，将包内 **BepInEx 文件夹**合并到游戏根目录，只覆盖 `KingdomAdvisor.dll`。不要形成 `BepInEx/BepInEx`，无需删除配置或缓存。
4. 启动游戏后在 `BepInEx/LogOutput.log` 核对 `Kingdom Advisor 0.6.19-preview.2 loaded`。F6 打开设置，F7 打开图鉴。

```text
游戏根目录/
├─ KingdomTwoCrowns.exe                 游戏原有文件
├─ winhttp.dll                          已有前置
├─ doorstop_config.ini                  已有前置
├─ dotnet/                              已有前置
└─ BepInEx/
   ├─ core/                            已有前置
   ├─ interop/                         前置生成，不在本包中
   ├─ config/local.kingdom.advisor.cfg  原有配置，保留
   └─ plugins/KingdomAdvisor/
      └─ KingdomAdvisor.dll            本包唯一运行文件
```

回退：退出游戏，恢复备份 DLL；必要时恢复配置。卸载本 Mod：仅移走 `BepInEx/plugins/KingdomAdvisor`，保留共享前置、其他 Mod 和存档。

复测时先核对日志中的加载版本，再在原先触发问题的场景使用神器。若仍闪退，保存本次 `LogOutput.log` 和崩溃日志，记录神器名称及移除本 Mod 后是否仍发生；不要将旧日志误作本次证据。

## 结论与校验

发现了[同游戏的已销毁对象访问崩溃案例](https://github.com/Zaykus/KingdomEnhanced/issues/16)，本次针对顾问中相似的读取风险做盲修复。没有用户崩溃堆栈，尚不能认定两者根因相同；框架或游戏自身的崩溃也不在本 DLL 的保证范围。

DLL SHA-256：`6F2EEB436D193E02AB4EE5D3A607E8F6BB7B9F1B629F191E435CEC54D5306F2E`。

源码：[v0.6.19-preview.2 标签](https://github.com/boyl/kingdom-advisor/tree/v0.6.19-preview.2)，基于 preview.1。确切提交和构建来源见随包 `BUILD.json`；详细调查与验证见 [修复记录](https://github.com/boyl/kingdom-advisor/blob/v0.6.19-preview.2/docs/specs/artifact-crash-blind-fix.md) 和发布附件 `VALIDATION.md`。

MIT 许可证，保留原项目版权声明，见随包 `LICENSE`。
