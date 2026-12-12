using System;
using System.IO;
using System.Reflection;
using BepInEx;
using BepInEx.Unity.IL2CPP;
using UnityEngine;
using KingdomAdvisor;

namespace AdvisorLocalTrial
{
    [BepInPlugin("local.ka.releasecheck", "Local Advisor Test", "1.0.0")]
    [BepInDependency("local.kingdom.advisor")]
    public sealed class LocalCheck : BasePlugin
    {
        // 只接受与当前验收插件同一构建、同一目录的单次请求。
        private static bool MatchOutput(Assembly plugin, string output)
        {
            if (!Path.IsPathFullyQualified(output) || !Directory.Exists(output)) return false;
#if KEYBOARD
            var version = typeof(KingdomAdvisor.Plugin).GetField("Version")?.GetRawConstantValue() as string;
            if (!Version.TryParse(version, out var release) || release.Build < 0 || release.Revision >= 0 ||
                plugin.GetType("KingdomAdvisor.MapTrial") != null || plugin.GetType("KingdomAdvisor.MenuProbe") != null ||
                typeof(AdvisorBehaviour).GetField("MenuRoot", BindingFlags.NonPublic | BindingFlags.Static) != null) return false;
            foreach (var item in Directory.EnumerateFileSystemEntries(output))
                if (!File.Exists(item) || !string.Equals(Path.GetFileName(item), "install.json", StringComparison.OrdinalIgnoreCase)) return false;
            return true;
#else
#if MENU
            var field = typeof(AdvisorBehaviour).GetField("MenuRoot", BindingFlags.NonPublic | BindingFlags.Static);
            if (!File.Exists(Path.Combine(output, "menu.request")) || File.Exists(Path.Combine(output, "menu.used")) ||
                File.Exists(Path.Combine(output, "menu-complete.txt")) || File.Exists(Path.Combine(output, "menu-failed.txt"))) return false;
#elif MAP
            var field = plugin.GetType("KingdomAdvisor.MapTrial")?.GetField("Folder", BindingFlags.Public | BindingFlags.Static);
            if (File.Exists(Path.Combine(output, "frames.csv"))) return false;
#else
#error 请明确指定 Map、Menu 或 Keyboard。
#endif
            return field?.GetValue(null) is string expected &&
                string.Equals(Path.TrimEndingDirectorySeparator(Path.GetFullPath(output)),
                    Path.TrimEndingDirectorySeparator(Path.GetFullPath(expected)), StringComparison.OrdinalIgnoreCase);
#endif
        }

        public override void Load()
        {
            var marker = Path.Combine(Path.GetDirectoryName(GetType().Assembly.Location), "request.once");
            if (!File.Exists(marker)) return;
            try
            {
                var age = (DateTime.UtcNow - File.GetLastWriteTimeUtc(marker)).TotalSeconds;
                var plugin = typeof(AdvisorBehaviour).Assembly;
                var request = File.ReadAllLines(marker);
                if (age < 0 || age > 100 || request.Length != 3 ||
                    !Guid.TryParse(request[0], out var id) || id != plugin.ManifestModule.ModuleVersionId ||
                    !int.TryParse(request[2], out int island) || island < 1 || !MatchOutput(plugin, request[1]))
                {
                    Log.LogWarning("STOP invalid or stale foreground request");
                    return;
                }
                File.Move(marker, marker + ".used");
                Scenario.Output = request[1];
                Scenario.Island = island;
                AddComponent<Scenario>();
            }
            catch (Exception ex) { Log.LogWarning("STOP foreground request " + ex.GetType().Name); }
        }
    }

    public sealed class Scenario : MonoBehaviour
    {
        public Scenario(IntPtr p) : base(p) { }
        internal static string Output;
        internal static int Island;
        private const BindingFlags Flags = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance | BindingFlags.Static;
        private static object Read(object o, string name) => o.GetType().GetField(name, Flags).GetValue(o);
        private double start = -1, ready = -1, playing = -1, next;
        private bool launched, done, closedAd;
        private string previous;
#if KEYBOARD
        private int step;
#endif

        private void Note(string message)
        {
            if (previous == message) return;
            File.AppendAllText(Path.Combine(Output, "progress.txt"), DateTime.UtcNow.ToString("O") + " " + message + Environment.NewLine);
            previous = message;
        }

        private void End(string reason)
        {
            done = true;
            Note(reason);
        }

        private static bool Visible(CanvasGroup g) => g && g.gameObject.activeInHierarchy && g.alpha > .01f;

        private static bool Blocked(Menu menu)
        {
            if (Visible(menu._openPanel) || menu.IsNetworkingPanelOpen()) return true;
            foreach (var panel in new[] {menu.confirmNewGamePanel, menu.confirmQuitPanel, menu.savePromptPanel,
                menu.saveFailurePanel, menu.loadInvalidVersionPanel, menu.genericDialogPanel})
                if (Visible(panel) && panel.interactable) return true;
            return false;
        }

        [Il2CppInterop.Runtime.Attributes.HideFromIl2Cpp]
        private void ContinueOnce(double t, Snapshot s)
        {
            var m = Managers._Inst;
            if (!m || !m.game || m.game.state != Game.State.Menu || !Menu.InstExists || !Menu.IsMenuShown || Level.isGenerating)
            {
                Note("waiting for main menu " + s.State + " " + ProgramDirector.state);
                return;
            }
            var menu = Menu._Inst;
            if (!menu || Blocked(menu)) { Note("waiting for unblocked menu"); return; }
            if (ready < 0) ready = t;
            if (t - ready < 2) return;

            // 只允许关闭一次已识别的 DLC 宣传页。存档、冲突、联网及其他对话框交给玩家。
            if (menu.promoPopup && (menu.promoPopup.IsOpen || menu.promoPopup.IsShowing))
            {
                if (!closedAd)
                {
                    closedAd = true;
                    Note("dismiss DLC promotion");
                    menu.promoPopup.OnButtonCancel();
                    ready = -1;
                }
                return;
            }
            var button = menu.continueButton;
            if (!menu.mainButtons || !menu.mainButtons.activeInHierarchy || !menu.interactable ||
                !button || !button.gameObject.activeInHierarchy || !button.IsInteractable() ||
                ProgramDirector.state != ProgramDirector.State.RunningGame)
            {
                Note("waiting for continue button");
                return;
            }
            launched = true;
            Note("continue once");
            button.Press();
        }

        public void Update()
        {
            if (done || Output == null) return;
            var t = Time.realtimeSinceStartupAsDouble;
            if (start < 0) start = t;
            if (t < next) return;
            next = t + .2;
            try
            {
#if KEYBOARD
                if (t - start > 140) { End("STOP timed out"); return; }
#else
                if (t - (playing < 0 ? start : playing) > 105) { End("STOP timed out"); return; }
#endif
                var active = typeof(AdvisorBehaviour).GetField("Active", Flags).GetValue(null);
                if (active == null) { Note("loading advisor"); return; }
                var s = (Snapshot)Read(Read(active, "reader"), "State");
                if (s == null || string.IsNullOrEmpty(s.State)) { Note("loading scene"); return; }
                if (s.Online || NetworkBigBoss.IsOnline || Managers.IsP2Playing) { End("STOP multiplayer"); return; }
                if (!launched && s.Playing) { End("STOP another actor continued"); return; }
                if (s.Island != Island)
                {
                    if (s.Playing || playing >= 0) End("STOP unexpected island");
                    else Note("waiting for expected island");
                    return;
                }
                if (!Application.isFocused) { Note("waiting for foreground"); return; }
                if (!launched)
                {
                    if ((bool)Read(active, "faulted")) { End("STOP advisor fault"); return; }
                    ContinueOnce(t, s);
                    return;
                }
                if (!s.Playing || s.State != "Playing" || Level.isGenerating || s.Players.Count != 1 ||
                    !s.Players[0].Local || s.Points.Count == 0)
                {
                    if (playing >= 0) End("STOP single player scene changed");
                    else Note("waiting for loaded single player scene " + s.State);
                    return;
                }
                if (playing < 0)
                {
                    playing = t;
                    Note("playing points=" + s.Points.Count + " day=" + s.Day + " focus=" + Application.isFocused);
                }
#if MENU
                bool failed = File.Exists(Path.Combine(Output, "menu-failed.txt"));
                if (!failed && !File.Exists(Path.Combine(Output, "menu-complete.txt"))) return;
                if (Menu.InstExists && (Menu.IsMenuShown || (Menu._Inst && Blocked(Menu._Inst))))
                {
                    Note("waiting for unblocked game");
                    return;
                }
                End(failed ? "menu failed, requesting quit" : "menu complete, requesting quit");
                Application.Quit();
#elif MAP
                End("control handed to MapTrial");
#elif KEYBOARD
                // 只观察键鼠操作后的控制器状态，不生成输入。
                if ((bool)Read(active, "faulted")) { End("STOP advisor fault"); return; }
                var c = Read(active, "Controller");
                bool enabled = ((BepInEx.Configuration.ConfigEntry<bool>)Read(Read(c, "settings"), "Enabled")).Value;
                bool open = (bool)Read(c, "Open");
                int tab = (int)Read(c, "Tab");
                var device = (string)Read(c, "Device");
                Note("focus=" + Application.isFocused + " visible=" + enabled + " open=" + open + " tab=" + tab + " device=" + device);
                if (t - playing < 2.5 || device != "键鼠") return;
                if (step == 0 && open && enabled && tab == 2) step = 1;
                else if (step == 1 && !open && enabled && tab == 2) step = 2;
                else if (step == 2 && open && enabled && tab == 0) step = 3;
                else if (step == 3 && !open && enabled && tab == 0) step = 4;
                else if (step == 4 && !open && !enabled && tab == 0) step = 5;
                else if (step == 5 && !open && enabled && tab == 0) { step = 6; ready = t; }
                else if (step == 6 && !open && enabled && t - ready > 3 && t - playing > 16 && Time.timeScale == 2)
                {
                    if (Menu.InstExists && (Menu.IsMenuShown || (Menu._Inst && Blocked(Menu._Inst)))) return;
                    active.GetType().GetMethod("WriteEvidence", Flags).Invoke(active, null);
                    File.Copy(Path.Combine(Paths.ConfigPath, "KingdomAdvisor", "runtime.txt"), Path.Combine(Output, "runtime.txt"));
                    End("completed settings, close, catalog, close, hide, show");
                    Application.Quit();
                }
#endif
            }
            catch (Exception ex)
            {
                done = true;
                Debug.LogWarning("STOP foreground driver " + ex.GetBaseException().GetType().Name);
            }
        }
    }
}
