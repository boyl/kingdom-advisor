using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using HarmonyLib;
using UnityEngine;

namespace KingdomAdvisor
{
    // 此文件仅由 build-trial.ps1 复制进临时工作区，正式构建不引用。
    internal static class MapTrial
    {
        public static readonly string Folder = @"__MAP_TRIAL_LIVE__";
        public static int Mode = 1, Builds, Shown;
        public static long MapTicks, BuildTicks;
        public static float Left;
        static int direction, previousRun = -1;
        static float anchor;
        static bool consecutive, done;
        static double start = -1, previous, previousAge, lost = -1;

        // 每组 9 秒，头 2 秒预热。0/1 关图，2/3 全岛，4/5 附近；奇数表示骑行。
        static readonly int[] sequence = {0, 2, 4, 1, 3, 5, 5, 3, 1, 4, 2, 0};
        static readonly StringBuilder rows = new StringBuilder(
            "cell,run,age,frameMs,mapMs,buildMs,builds,shown,x,points,left,focused\n");

        public static void Pause()
        {
            direction = 0;
            consecutive = false;
            if (start >= 0 && lost < 0) lost = Time.realtimeSinceStartupAsDouble;
        }

        public static void Tick(Snapshot s, AdvisorController controller)
        {
            if (done) return;
            if (!Application.isFocused || !s.Playing || s.Online || s.Players.Count != 1 || !s.Players[0].Local)
            {
                Pause();
                return;
            }
            var manager = Managers._Inst;
            var player = manager && manager.kingdom ? manager.kingdom.playerOne : null;
            if (!player || !player.hasLocalAuthority)
            {
                Pause();
                return;
            }

            var now = Time.realtimeSinceStartupAsDouble;
            float x = player.transform.position.x;
            if (start < 0)
            {
                if (x > 42) { direction = -1; return; }
                direction = 0;
                start = now + 6;
                anchor = x;
            }
            // 失焦时停止计时，跳过跨越暂停的那一帧。
            if (lost >= 0) { start += now - lost; lost = -1; }
            if (previousRun >= 0 && previousAge >= 2 && consecutive)
            {
                double mapMs = MapTicks * 1000.0 / Stopwatch.Frequency;
                double buildMs = BuildTicks * 1000.0 / Stopwatch.Frequency;
                rows.AppendLine(FormattableString.Invariant(
                    $"{sequence[previousRun]},{previousRun},{previousAge:F3},{(now-previous)*1000:F3},{mapMs:F4},{buildMs:F4},{Builds},{Shown},{x:F3},{s.Points.Count},{Left:F3},1"));
            }
            MapTicks = BuildTicks = 0;
            Builds = Shown = 0;

            double age = now - start;
            int run = age < 0 ? -1 : (int)(age / 9);
            if (run >= sequence.Length)
            {
                direction = 0;
                done = true;
                File.WriteAllText(Path.Combine(Folder, "frames.csv"), rows.ToString());
                Application.Quit();
                return;
            }
            if (run != previousRun)
            {
                File.AppendAllText(Path.Combine(Folder, "progress.txt"),
                    $"{run} x={x} anchor={anchor} focus={Application.isFocused} screen={Screen.width}x{Screen.height}\n");
                File.WriteAllText(Path.Combine(Folder, "partial.csv"), rows.ToString());
            }

            int scenario = run < 0 ? 0 : sequence[run];
            Mode = scenario / 2;
            controller.MapNearby = Mode == 2;
            if (scenario % 2 == 0) direction = 0;
            else if (x >= anchor + 9) direction = -1;
            else if (x <= anchor - 9 || direction == 0) direction = 1;
            previous = now;
            previousAge = run < 0 ? 0 : age - run * 9;
            previousRun = run;
            consecutive = true;
        }

        // 只接管本地玩家 0 的水平轴，保留坐骑与原生镜头移动。
        public static void ApplyAxis(Rewired.Player player, int axis, ref float value)
        {
            if (direction != 0 && axis == 0 && Application.isFocused && player.id == 0)
                value = direction;
        }
    }

    [HarmonyPatch(typeof(Rewired.Player), "GetAxis", new Type[]{typeof(int)})]
    internal static class TrialAxis
    {
        static void Postfix(Rewired.Player __instance, int __0, ref float __result) =>
            MapTrial.ApplyAxis(__instance, __0, ref __result);
    }

    [HarmonyPatch(typeof(Rewired.Player), "GetAxisRaw", new Type[]{typeof(int)})]
    internal static class TrialRawAxis
    {
        static void Postfix(Rewired.Player __instance, int __0, ref float __result) =>
            MapTrial.ApplyAxis(__instance, __0, ref __result);
    }
}
