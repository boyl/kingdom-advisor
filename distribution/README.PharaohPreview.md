# 王国顾问：法老之地盲适配预览版

版本：`0.6.19-preview.1`，2026-12-02。此包仅含 Mod，尚未做 DLC 实机验收，作为 GitHub Pre-release 提供。

## 本次内容

- 新增 29 条中英图鉴，总计 174 条：7 种坐骑、4 件神器、13 类任务设施、法老编队旗帜、拆除隐士、标枪商店、工匠小屋和标枪兵雕像。
- 补齐对应地图及附近说明、坐骑解锁点和当前神器名称；新增标枪兵独立人口统计与潜伏者敌人名称。
- 保留旧主题识别，在埃及主题显示相应旗帜与季节说明。新增任务交互不进入连续投币范围。
- 费用、库存、锁定和施工状态沿用游戏对象读取。不提供未经验证的谜题答案、神器精确数值或组合效果。

## 前置与兼容范围

需要 Windows x64 版《Kingdom Two Crowns》和可工作的 **BepInEx 6 Unity IL2CPP** 前置。已有前置的用户只替换本包 DLL；包内没有加载器、游戏程序集或 interop 缓存。

本次静态核对的是 Unity `6000.3.8f1` / 元数据 `39`。48 个自动测试脚本及 3 项新版专项检查通过；新旧接口均编译通过，产物哈希一致。**离线解析成功不代表新版游戏能完成加载器启动、Hook 或 DLC 游玩。** 单机、分屏、真实联机、游戏内文字和性能均待实机验证。

本次离线生成采用既有修订 #788 前置（Il2CppInterop 1.5.3、Cpp2IL 属性解析修复）。其来源为 [王国顾问 0.6.18 发布页](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.18)，资产名称为 `KingdomAdvisor-0.6.18-Complete.zip`；[下载入口](https://github.com/boyl/kingdom-advisor/releases/download/v0.6.18/KingdomAdvisor-0.6.18-Complete.zip)及[整合包安装文档](https://github.com/boyl/kingdom-advisor/blob/v0.6.18/distribution/README.Complete.md)。它是项目修订前置，不能等同于官方原版 #788，也尚未在本次新版游戏上实机验收。首次安装请先阅读该前置文档；本预览包不承担整合包安装。

## 手动升级

1. 保存并退出游戏。Steam → 游戏 → 管理 → 浏览本地文件，找到直接包含 `KingdomTwoCrowns.exe` 的目录。
2. 备份旧 `BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll` 和 `BepInEx/config/local.kingdom.advisor.cfg`。
3. 解压本包，将包内 **BepInEx 文件夹**合并到游戏根目录，仅覆盖 `KingdomAdvisor.dll`。本包无安装器，无需为复制文件安装 PowerShell。
4. 手动启动游戏后，在 `BepInEx/LogOutput.log` 核对 `Kingdom Advisor 0.6.19-preview.1 loaded`。F6 打开设置，F7 打开图鉴。首次启动是否成功仍属于待验收项。

```text
游戏根目录/
├─ KingdomTwoCrowns.exe                 游戏原有文件
├─ winhttp.dll                          已有前置
├─ doorstop_config.ini                  已有前置
├─ dotnet/                              已有前置
└─ BepInEx/
   ├─ core/                             已有前置
   ├─ interop/                          前置生成，不在本包中
   ├─ config/                           保留现有配置
   └─ plugins/KingdomAdvisor/
      └─ KingdomAdvisor.dll             本包唯一运行文件
```

不要把 ZIP 外层文件夹放入游戏目录，也不要形成 `BepInEx/BepInEx`。没有更改原快捷键、配置键或功能默认值。

回退：退出游戏后恢复备份的 DLL；必要时恢复备份的 Mod 配置。卸载本 Mod：只移走 `BepInEx/plugins/KingdomAdvisor`；保留共享前置、其他插件、配置和游戏存档。

若前置尚未载入插件就报错，替换这个 DLL 不会解决加载器问题；保留启动日志以便区分阶段。

## 文件核对与源码

DLL SHA-256：

```text
05404F349B5D143134039865352A77B9FAEB122E576F31720DDED181A7393491
```

源码：[v0.6.19-preview.1 标签](https://github.com/boyl/kingdom-advisor/tree/v0.6.19-preview.1)，基于 0.6.18。完整静态验证及未验证范围见 [适配记录](https://github.com/boyl/kingdom-advisor/blob/v0.6.19-preview.1/docs/specs/pharaoh-blind-compatibility.md)。

MIT 许可证，保留原项目版权声明，见随包 `LICENSE`。
