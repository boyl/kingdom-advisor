using System;
using System.IO;
using UnityEngine;

namespace KingdomAdvisor
{
    // 仅注入独立的菜单验收副本。使用原 PreviewCapture 场景，不触发截图或生成输入。
    public sealed partial class AdvisorBehaviour
    {
        internal const string MenuRoot = @"__MENU_DIRECTORY__";
        internal static int MenuPaintedTab = -1;
        private bool menuRunning, menuStopped, menuMatched;
        private int menuFont, menuIsland;
        private string MenuPath(string file) => Path.Combine(MenuRoot, file);

        private bool MenuReady(float now)
        {
            if (menuStopped || !captured) return false;
            var s = reader.State;
            var cfg = Plugin.Instance.Settings;
            bool ready = Application.isFocused && s.Playing && s.State == "Playing" &&
                !s.Online && !NetworkBigBoss.IsOnline && !Managers.IsP2Playing &&
                s.Players.Count == 1 && s.Players[0].Local && s.Points.Count > 0;
            if (!menuRunning)
            {
                if (!ready || !File.Exists(MenuPath("menu.request"))) return false;
                File.Move(MenuPath("menu.request"), MenuPath("menu.used"));
                menuFont = cfg.FontSize.Value;
                menuIsland = s.Island;
                menuRunning = true;
                if (!cfg.Enabled.Value || cfg.PreviewCapture.Value || cfg.HudPreviewCapture.Value || Controller.Open)
                {
                    StopMenu("要求界面开启、两种预览关闭、面板关闭");
                    return false;
                }
                File.WriteAllText(MenuPath("menu-events.csv"),
                    "utc,step,language,font,open,tab,painted,section,settingsDropdown,resourceDropdown,selected,linked,matched,leak,blocked,focus,points\n");
                cfg.PreviewCapture.Value = true;
                previewAt = now + .16f;
            }
            if (!ready || s.Island != menuIsland || faulted || Controller.MovementLeakFrames != 0)
            {
                StopMenu("失去焦点、单人场景改变、插件故障或发生移动输入泄漏");
                return false;
            }
            if (previewStage > 232)
            {
                if (Controller.Open || Controller.MapFocus || Controller.Hold.Active || Controller.ReleaseGuardCount != 0 ||
                    Controller.Blocks(s.Players[0].Id) || cfg.FontSize.Value != menuFont ||
                    cfg.PreviewCapture.Value || previewLanguage != -1)
                    throw new InvalidOperationException("菜单或预览配置未恢复");
                WriteEvidence();
                File.WriteAllText(MenuPath("menu-complete.txt"), DateTime.UtcNow.ToString("O"));
                menuRunning = false;
                menuStopped = true;
                return false;
            }
            return true;
        }

        private void MenuStep()
        {
            if (previewStage % 2 == 0)
            {
                MenuPaintedTab = -1;
                return;
            }
            var c = Controller;
            var s = reader.State;
            var cfg = Plugin.Instance.Settings;
            bool linked = c.Tab == 1 && !string.IsNullOrWhiteSpace(c.PointCatalogKey) &&
                c.FilteredPoints(s, s.Players[0]).Length > 0;
            bool blocked = c.Blocks(s.Players[0].Id);
            string language = Localization.English ? "en" : "zh";
            File.AppendAllText(MenuPath("menu-events.csv"), FormattableString.Invariant(
                $"{DateTime.UtcNow:O},{previewStage},{language},{cfg.FontSize.Value},{c.Open},{c.Tab},{MenuPaintedTab},{c.Section},{c.SettingsDropdown},{c.ResourceDropdown},{c.Selected},{linked},{menuMatched},{c.MovementLeakFrames},{blocked},{Application.isFocused},{s.Points.Count}\n"));

            int scenario = previewStage < 128 ? (previewStage % 32) / 2 : 8;
            int tab = scenario < 8 ? 2 : scenario < 10 ? 0 : scenario == 10 ? 1 :
                scenario == 11 ? 3 : scenario == 12 ? 4 : scenario < 15 ? 5 : -1;
            if (c.Open != (tab >= 0) || (c.Open && c.Tab != tab) || MenuPaintedTab != tab || blocked != c.Open ||
                c.SettingsDropdown != (scenario == 7) || c.ResourceDropdown != (scenario == 14) ||
                (scenario == 10 && !linked) || (scenario == 11 && !menuMatched) ||
                (scenario == 6 && c.Focus != c.SettingsItems.Length - 1) ||
                (scenario == 7 && c.SettingsItems[c.Focus].Id != OptionId.Font))
                throw new InvalidOperationException("场景状态或绘制不匹配，步骤 " + previewStage);
            if (previewStage >= 128)
            {
                int page = ((previewStage - 128) % 26) / 2;
                if (c.Selected != Math.Min(page * Math.Max(1, c.VisibleRows), Catalog.Entries.Length - 1))
                    throw new InvalidOperationException("图鉴页未命中，步骤 " + previewStage);
            }
            menuMatched = false;
        }

        private void StopMenu(string reason)
        {
            if (!menuRunning) return;
            menuRunning = false;
            menuStopped = true;
            var cfg = Plugin.Instance.Settings;
            cfg.PreviewCapture.Value = false;
            cfg.FontSize.Value = menuFont;
            previewLanguage = -1;
            view.PreviewTarget = null;
            Controller.Close();
            File.WriteAllText(MenuPath("menu-failed.txt"), DateTime.UtcNow.ToString("O") + " " + reason);
        }
    }
}
