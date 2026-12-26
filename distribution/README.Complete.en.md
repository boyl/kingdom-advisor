# Kingdom Advisor — Complete loader + mod (0.6.21)

For Windows x64. Includes **Kingdom Advisor 0.6.21, BepInEx 6.0.0-be.788 + 5b766a3 and Il2CppInterop 1.5.3**. See `THIRD-PARTY-NOTICES.md` for the two Cpp2IL parser modifications.

**Upgrading from a preview**　If your preview loader is working, choose ModOnly and replace just the Advisor DLL. Complete replaces the loader and does not include the build-specific preview runtime patch for artifacts.

In local co-op, wallet counters stay separate when players share a camera or switch to split screen. “Explored this visit” keeps discovered areas through day changes, pauses and brief loading transitions on the same island. Changing saves or islands starts a new range. The mod keeps this information in memory.

The 174-entry bilingual catalog includes Pharaoh Lands mounts, artifacts and structures. Javelin throwers have a separate population count. The panel still shows artifact names and mount ability cooldowns.

The optional [map and menu test tools on GitHub](https://github.com/boyl/kingdom-advisor/tree/v0.6.21/tools/acceptance) are available separately from the player packages.

### Install PowerShell 7 for the GitHub one-click installer

Windows 10/11's built-in Windows PowerShell 5.1 cannot run this installer. Windows Terminal does not imply PS7 is installed. Nexus manual packages do not need this step.

1. **Microsoft's official Windows x64 download:** [PowerShell-7.6.6-win-x64.msi](https://github.com/PowerShell/PowerShell/releases/download/v7.6.6/PowerShell-7.6.6-win-x64.msi).
2. Alternative: [official release page](https://github.com/PowerShell/PowerShell/releases/tag/v7.6.6) and [Microsoft Windows installation guide](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows). Select `PowerShell-7.6.6-win-x64.msi` under Assets.
3. Run the MSI and complete the wizard, retaining the default installation directory and “Add PowerShell to Path” option. PS7 installs alongside Windows PowerShell 5.1.
4. Close the previous missing-PS7 window, return to the extracted mod folder and double-click **INSTALL.cmd** again. Do not double-click install.ps1 or run inside the ZIP.
5. If PS7 is still missing, check that Start contains “PowerShell 7”, or that `C:\Program Files\PowerShell\7\pwsh.exe` exists. The launcher checks PATH and the default directory. Include the error message when reporting problems.

## One-click installation

1. Save and exit the game. Back up saves separately if desired; the installer never accesses saves.
2. Extract the entire archive to a normal directory. Do not run inside the ZIP or manually merge `payload` into an old loader first.
3. Double-click **INSTALL.cmd**. Requires PowerShell 7; if absent, install it using the link shown by the launcher, then retry. Windows PowerShell 5.1 is not used.
4. Steam libraries are detected automatically. If multiple or none are found, enter the directory containing `KingdomTwoCrowns.exe`. UAC is requested only if access is denied; cancellation fails the install.
5. Wait for “Installation verified”. First game launch downloads matching Unity libraries and generates interop. This can take several minutes. A delayed window does not mean a crash.
6. F7 opens the catalog, F6 opens settings. Preserve logs and roll back if startup fails.

The installer verifies every payload hash, backs up old files, replaces the complete `BepInEx/core` and `dotnet` directories, and moves old `interop` and `cache` into backup for regeneration. It preserves saves, settings, unrelated game files and other plugins; replaces the mod DLL and root loader files; and restores on failure. Incomplete recovery is explicitly reported.

```text
Extracted archive/
├─ INSTALL.cmd                       ← run this
├─ install.ps1 / manifest.json
├─ README.md / README.en.md
├─ licenses/ / sources/              (not installed into game)
└─ payload/
   ├─ winhttp.dll / doorstop_config.ini / .doorstop_version / changelog.txt
   ├─ dotnet/
   └─ BepInEx/
      ├─ core/
      └─ plugins/KingdomAdvisor/KingdomAdvisor.dll
```

```text
Installed game directory/
├─ KingdomTwoCrowns.exe
├─ KingdomTwoCrowns_Data/             (unchanged)
├─ winhttp.dll / doorstop_config.ini / .doorstop_version
├─ dotnet/
├─ .install-backups/                  (old environment and install record)
└─ BepInEx/
   ├─ core/                          (#788 + two parser patches)
   ├─ config/                        (preserved or created at first launch)
   ├─ interop/                       (generated; not bundled)
   ├─ unity-libs/                    (downloaded at first launch; not bundled)
   ├─ LogOutput.log
   └─ plugins/
      ├─ other plugins/              (preserved; compatibility unverified)
      └─ KingdomAdvisor/KingdomAdvisor.dll
```

## Explicit path, rollback and removal

```powershell
pwsh -NoProfile -File .\install.ps1 -GamePath 'D:\SteamLibrary\steamapps\common\Kingdom Two Crowns'
```

Exit the game and use the backup path printed by the installer:

```powershell
pwsh -NoProfile -File .\install.ps1 -GamePath 'D:\SteamLibrary\steamapps\common\Kingdom Two Crowns' -Rollback 'D:\SteamLibrary\steamapps\common\Kingdom Two Crowns\.install-backups\KingdomAdvisor-date-id'
```

Rollback verifies current files and stops if later updates modified them. It restores the previous core, runtime, caches, loader and mod; newly generated directories are moved to the backup's `after` folder. Saves remain untouched. Keep required backups. To remove only the mod, move `BepInEx/plugins/KingdomAdvisor` out of the game. Use rollback to undo the entire installation.

For issues, provide `BepInEx/LogOutput.log`, game version/source and archive name. `sources/patch-788-stage.ps1` reproduces parser changes and is not the install entry point.

## Controls and limitations

After launch, look for `Kingdom Advisor 0.6.21 loaded` in `BepInEx/LogOutput.log` to confirm the update.

Press F4 to toggle the HUD, F6 for settings and F7 for the catalog. Unlimited purse capacity, teleportation and unlimited stamina default to off. Game speed defaults to 1×. The countdown shows time to the next day or night transition.

Pharaoh Lands mappings passed offline checks. Some DLC content draws on public sources. We have not tested every entry locally in-game. No issues with those entries have been reported so far. Testing of artifact combat and two-machine multiplayer remains limited. Previously reported crashes during artifact combat may still occur.
