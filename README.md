# IDMPopupBlocker

So you decided to use IAS, but this popup always in the way?

![IDM](https://files.catbox.moe/9efh0k.png)

This script is the solution. A single self-contained `.cmd` file that blocks the **"Internet Download Manager free trial period has expired"** popup without modifying `Idm` at all.

## Usage

Run `IDMPopupBlocker.cmd` (double-click) and choose a menu option:

| Menu | Parameter | Function |
|---|---|---|
| `[1] Patch` | `/patch` | Builds the DLL from the embedded C source → injects it into IDM → installs the watcher + autostart. |
| `[2] Test Show Popup` | `/test` | Triggers the trial-expired popup and reports whether it appears. Exit code `0` = no popup (patch active), `5` = popup appeared. |
| `[3] Restore` | `/restore` | Stops the watcher, removes autostart, restarts IDM unpatched (popup comes back). |
| `[0] Exit` | — | Exit. |

`/patch`, `/test`, and `/restore` run unattended (no pause). Like IAS.cmd, you can also set `_patch=1`, `_test=1`, or `_restore=1` in the header section of the file.

No Administrator rights are required (everything is per-user: `HKCU`, `%LOCALAPPDATA%`, injecting into the user's own IDM process).

## Working Files

Stored in `%LOCALAPPDATA%\IDMPopupBlocker\`:

- `IDMPopupFix.dll` — the auto-built patch DLL.
- `watch_inject.ps1` — the watcher (extracted from the cmd).
- `idmfix_appinit.c` — extracted C source (build leftover, for reference).

Nothing is added to or modified in the IDM folder; `IDMan.exe` stays original.

## Notes & Troubleshooting

- **After an IDM update**: just run `[1] Patch` again (the DLL is rebuilt, IDM is restarted, and the watcher handles future starts).
- **Elevated IDM**: if `IDMan.exe` is running as Administrator (elevated), injection from the non-elevated script is rejected (different integrity level). Close IDM and run Patch again from the normal script.
- **Quick test without opening the popup**: `IDMPopupBlocker.cmd /test` → exit code 0 means no popup appeared.
- **Turn the patch off permanently**: run `[3] Restore`; the watcher stops, autostart is removed, IDM behaves normally again.
- **Full cleanup**: after Restore, delete the `%LOCALAPPDATA%\IDMPopupBlocker` folder.

## License

This project is licensed under the GNU General Public License v3.0 (GPL-3.0).
See [LICENSE](LICENSE) for the full license text.
