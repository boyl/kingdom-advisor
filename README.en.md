# Kingdom Advisor 0.6.21

[简体中文](README.md) · [Changelog](CHANGELOG.md) · [GitHub Releases](https://github.com/boyl/kingdom-advisor/releases) · [Nexus Mods](https://www.nexusmods.com/kingdomtwocrowns/mods/43?tab=files)

An in-game overlay for Kingdom Two Crowns. The map shows locations and enemy groups. The advisor tracks resources, population, technology, mount status and the day/night cycle. Approach a building to see costs, stock and upgrade requirements. **Press F6 for settings, F7 for the catalog or F4 to toggle the HUD.**

## What's new in 0.6.21

In local co-op, wallet counters stay separate when players share a camera or switch to split screen. “Explored this visit” keeps discovered areas through day changes, pauses and brief loading transitions on the same island. Changing saves or islands starts a new range. The mod keeps this information in memory.

Developers can use the optional [map test tools](tools/acceptance/map/README.md) in the GitHub repository. The installation packages exclude these tools.

## Catalog and HUD

- **Pharaoh Lands** content includes seven mounts, four artifacts and 13 kinds of quest locations. The bilingual catalog has 174 entries. The map and nearby panel show location details. Javelin throwers have their own population count, and enemy reports identify tree lurkers.
- **HUD rendering** draws decorations and text only during repaint. Adjacent pixels in each icon row share a rectangle. Each map event reuses the pointer position and line height for that viewport.
- **Combat information** reads the equipped artifact type from the ruler and skips invalid objects. The HUD shows mount readiness and cooldowns.

## Choose one package

The Windows x64 game requires BepInEx 6 for Unity IL2CPP. GitHub's automatic Source code archives are for development.

| Situation | [GitHub 0.6.21](https://github.com/boyl/kingdom-advisor/releases/tag/v0.6.21) | Nexus manual package |
|---|---|---|
| Working loader, updating only the mod | `KingdomAdvisor-0.6.21-ModOnly.zip` · [Guide](distribution/README.ModOnly.en.md) | `ModOnly-Manual` |
| First installation or full loader replacement | `KingdomAdvisor-0.6.21-Complete.zip` · [Guide](distribution/README.Complete.en.md) | `Complete-Manual` |

**Complete** uses the modified BepInEx 6.0.0-be.788 distribution from 0.6.18. Changes to `LibCpp2IL.dll` and `Cpp2IL.Core.dll` address `AndroidManager / RawPropertyType` errors during initial assembly generation. See the [loader compatibility record](docs/acceptance/bepinex-738-compatibility.md).

**Upgrading from a preview?** This Complete bundle excludes the previous preview's game-build-specific `Il2CppInterop.Runtime.dll` patch. ModOnly replaces only the advisor DLL and leaves your installed loader in place. Avoid reapplying an old build-specific patch after a game update.

## Install or upgrade

1. Save and quit the game. In the Steam library, right-click the game and select **Manage → Browse local files**. The game root is the folder containing `KingdomTwoCrowns.exe`.
2. Before upgrading, back up the existing advisor DLL and `BepInEx/config/` outside the game folder. Extract the ZIP and follow the instructions for your download.
   - **GitHub installer** requires [PowerShell 7 for Windows x64](https://github.com/PowerShell/PowerShell/releases/download/v7.6.6/PowerShell-7.6.6-win-x64.msi) ([Microsoft's installation guide](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows)). Double-click the extracted `INSTALL.cmd` and select the game root. The installer backs up and verifies files. Complete replaces the loader and backs up old generated caches while preserving settings, other plugins and saves.
   - **Nexus manual packages** require no PowerShell. For ModOnly, merge the extracted `BepInEx` folder into the game root and overwrite only the advisor DLL. For Complete, back up the old loader, then follow the [manual guide](distribution/nexus/README.en.md) and [placement diagram](distribution/nexus/INSTALLATION.png) to avoid mixing loader versions.
3. Launch the game normally. Initial assembly generation may require an internet connection to download Unity libraries and can take several minutes. Press **F6** or **F7** in-game to check the overlay.

```text
Kingdom Two Crowns/
├─ KingdomTwoCrowns.exe              Original game files
├─ KingdomTwoCrowns_Data/
├─ winhttp.dll                       Shared loader
├─ doorstop_config.ini
├─ .doorstop_version
├─ changelog.txt
├─ dotnet/
└─ BepInEx/
   ├─ core/                          Shared loader
   ├─ plugins/KingdomAdvisor/
   │  └─ KingdomAdvisor.dll          Advisor plugin
   ├─ config/                        Generated and preserved on upgrade
   └─ interop/                       Generated locally by the loader
```

To install GitHub ModOnly manually, copy the DLL from `payload/BepInEx/plugins/KingdomAdvisor/` to the location shown above. Leave the outer `payload` folder out of the game directory and avoid creating `BepInEx/BepInEx`.

**Rollback and removal** require the game to be closed. For a plugin-only update, restore the previous DLL and your backed-up configuration if necessary. After a loader replacement, follow the package guide to restore the full backup. GitHub installer backups are in `.install-backups/` under the game root. To uninstall just the advisor, remove only `BepInEx/plugins/KingdomAdvisor/`. Keep the shared loader, other plugins, settings and saves.

## Controls

| Input | Action |
|---|---|
| F4 / F6 / F7 | Toggle HUD / Settings / Catalog |
| Mouse | Drag cards or click a map marker to inspect it. With teleport enabled, hold for 0.8 seconds to teleport or release early to cancel |
| Left stick click | Tap to open or close the panel. Hold for 0.8 seconds to toggle the HUD. This button is configurable |
| Left stick / Right stick | Move or navigate the panel / Move the cursor |
| LB, RB / LT, RT | Change tabs / Turn pages |
| D-pad, A, B | Navigate, confirm, go back |

- **Catalog and map.** Search the catalog in Chinese or English. Switch between Full Island and Nearby and filter markers by type. Hidden locations remain searchable. Show on map temporarily highlights a location without teleporting. The journal keeps the last observations from islands you have left.
- **Display.** The map, advisor, nearby details and alerts start enabled with transparent backgrounds. The main panel starts at 71% opacity. Use F6 → Display & appearance or Map markers to customize them. The countdown estimates real time at the current game speed. It cannot predict enemy arrival or a safe return time.
- **Language.** The default follows the game, using Simplified Chinese for Chinese variants and English for other languages. Change it under F6 → Catalog and journal → Language.
- **Gameplay assists.** Speed defaults to 1×. Unlimited purse capacity, unlimited stamina, teleport and hold to buy are off by default. Hold to buy works in single-player and for the host's local players. Release to stop. New Pharaoh Lands quest interactions are excluded. **Clearing selected resources takes effect immediately without a second prompt.**

## Compatibility and diagnostics

The mod compiled against both the earlier game interfaces and those from Unity 6000.3.8f1. Offline tests covered icon rendering, text placement, map hit detection and split-screen layout. Some DLC content draws on public sources. We have not tested every entry locally in-game. No issues with those entries have been reported so far. Testing of artifact combat and two-machine multiplayer remains limited. Previously reported crashes during artifact combat may still occur. Frame rates depend on the scene and hardware.

- Settings are stored in `BepInEx/config/local.kingdom.advisor.cfg`. Upgrades retain the existing keys and saved options.
- The journal and diagnostics are in `BepInEx/config/KingdomAdvisor/`. The mod saves an initial gameplay screenshot. Press F9 for another.
- If the overlay is missing, try F4 and check `BepInEx/LogOutput.log` for `Kingdom Advisor 0.6.21 loaded`. When reporting an issue, include the game version, package name, steps to reproduce and relevant log lines with personal information removed.

[MIT license](LICENSE) · [Third-party notices](distribution/THIRD-PARTY-NOTICES.md)
