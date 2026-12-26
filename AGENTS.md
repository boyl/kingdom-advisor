# 王国顾问项目说明

## 可选的前台验收

按改动影响选择验收脚本。修改设置、图鉴、地图、快捷键、输入拦截或绘制性能时可选用下列场景。日常修改无需全部执行，脚本也不会随玩家安装包分发。使用 PowerShell 7，在仓库根目录运行。

| 想核对的内容 | 可选入口 | 实际检查 |
| --- | --- | --- |
| 正式版键盘交互 | [短巡检](tools/acceptance/MenuScenarios.md)和 [Keyboard 驱动](tools/acceptance/driver/README.md) | 在前台依次按 F6 两次、F7 两次、F4 两次。核对设置和图鉴开关、界面隐藏恢复、移动输入及结束状态。驱动只观察，不代按键。 |
| 菜单绘制和功能 | [菜单长巡检](tools/acceptance/MenuScenarios.md) | 在单人游戏中用独立验收插件走 232 步，检查 116 个结果，含中英文、两档字号、设置、图鉴翻页、地点跳地图、岛屿记录和资源下拉框。 |
| 地图平移和性能 | [地图验收](tools/acceptance/map/README.md) | 在单人游戏中跑 12 轮关图、全岛、附近、站立和骑行。用根目录的 test-nearby-follow.ps1 追加连续性检查。 |
| 不开游戏的局部回归 | test-map-cache.ps1 和 tools/acceptance/Test-MenuScenarios.ps1 -SelfTest | 只验证布局和日志检查逻辑。不能代替实机操作。 |

使用已备份的单人测试档，确认当前槽位、岛号和游戏速度。可按[一次性驱动说明](tools/acceptance/driver/README.md)自动进入当前存档并在完成后正常退出。角色可能移动并触发游戏自动保存。运行期间保持前台，避免手动选档、传送或操作角色。若检测到冲突或异常，先正常退出，核对备份和测试期间的进度，恢复原插件并移除临时驱动。

只把对应轮次的运行记录交给检查脚本。区分离线自检、游戏内自动巡检、真实前台按键和用户验收。不要把探针副本算作正式 DLL 的实机证据。正式发布沿用 release-gate.ps1。禁止提交本机路径、请求文件、存档、个人配置和临时测试 DLL。

钱袋叠字或跨天探索回归可选用[双人钱袋与跨天检查](tools/acceptance/map/README.md#可选的双人钱袋与跨天检查)。地图试验构建增加 `-CheckCoopAndDay`，前台结束后再运行 `./tools/acceptance/map/check-coop-day.ps1 -Root $live`。双人余额使用游戏内模拟，跨天需真实单人存档。
