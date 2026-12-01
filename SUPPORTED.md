# Supported Build

Niko Head targets one clean GTA VI Xbox build. The installer does not depend on any runtime, launcher, cache, save, or graphics setting.

| Item | Value |
|---|---|
| Game | GTA VI Xbox |
| Build | v1.0.2.1 |
| Archive | `packs.rpf` |
| Archive size | 4,798,213,264 bytes |
| Clean SHA-256 | `ed6c55c60112704f7e551cfbb2446f7f069bfd7caa1c257bc427595cf7434651` |
| Installed SHA-256 | `ce32c6218c801b0b1fe62a0cbe96ddcd7a5739ca47afe4aa7f89696c2b16c332` |

The installer refuses any other archive hash. It does not guess offsets or write to an unknown build.

## Scope

Installed appearance:

- head
- face
- face skin
- hair
- beard
- brows
- lashes
- eyes
- teeth

Not changed:

- clothing slots
- wardrobe and outfit look IDs
- accessories
- save files
- `victory.ini`, `victory.exe`, cache, and launcher files

Body skin and body mesh are not part of version 1.0.0.

## Requirements

- Windows 10 or Windows 11, x64
- Windows PowerShell 5.1
- A clean `packs.rpf` with the SHA-256 listed above
- At least 64 MB of free space for the installer payload and logs
- The game must be closed while installing or uninstalling

## Usage

1. Extract the repository to any folder.
2. Double-click `install.bat`.
3. Select the game folder that contains `packs.rpf` and `game_scarlett_master.exe`.
4. Wait for the final archive verification.
5. Launch the game with the runtime of your choice.

You can also drag the game folder onto `install.bat`.

To remove the mod, double-click `uninstall.bat` and select the same folder.

To inspect the current state without writing anything, double-click `check.bat`.

## How It Works

The payload contains only the changed byte ranges. Each range stores both the original and patched bytes, so the installer can apply, verify, and remove the patch without a full 4.8 GB backup.

The installer:

1. Validates the manifest and payload hashes.
2. Verifies the clean archive SHA-256.
3. Checks every original range hash.
4. Writes the nine patched ranges.
5. Verifies the installed archive SHA-256.
6. Restores the original ranges if any step fails.

The uninstaller restores the original ranges and verifies the clean archive SHA-256.

## Troubleshooting

**`packs.rpf is locked`**  
Close the game and every tool that has the archive open, then retry.

**`Unsupported archive`**  
The folder does not contain the supported clean build. The message prints the expected and found SHA-256 values. The installer does not modify unknown archives.

**`game_scarlett_master.exe was not found`**  
Select the game build folder itself, not its parent folder.

**`Not enough free disk space`**  
Free at least 64 MB and retry. A full backup is not required.

**Access denied**  
Move the game build to a folder writable by the current user, or run the installer with the required permissions.

**Antivirus warning**  
The installer writes into a game archive and runs PowerShell. Add the repository folder and the game folder to the antivirus exclusions if needed.

Logs and state are stored in `%LOCALAPPDATA%\NikoHead`.

## Integrity

- No network access.
- No telemetry.
- No save-file access.
- No runtime or launcher modifications.
- Every write is limited to the byte ranges declared in `payload/manifest.json`.
- The payload and final archive are verified with SHA-256.

## Maintainer Notes

`tools/build_payload.py` regenerates `payload/manifest.json` and `payload/ranges.bin` from a clean archive and the tested head/hair archive. It requires Python 3 and NumPy.

```text
python tools/build_payload.py --original <clean packs.rpf> --patched <headhair packs.rpf> --out payload --gap 4096
```

The generated payload is deterministic for the same input archives and gap value.

## Legal

This repository does not contain the game, the original archive, or extracted original assets. The payload contains modified game data. Use it only with a legally owned copy of the game. Do not use it online. The project is not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.
