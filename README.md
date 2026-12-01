<p align="center">
  <b>English</b> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <img src="assets/logo.svg" alt="GTA VI Niko Bellic Face Swapper" width="480">
</p>

# GTA VI Niko Bellic Face Swapper

### Replace Niko's head, face and hair in GTA VI (Xbox build v1.0.2.1) on PC with a Windows installer

[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-0078D4)](#requirements)
[![Installer](https://img.shields.io/badge/installer-Batch%20%2B%20PowerShell-5391FE)](#install)
[![Status](https://img.shields.io/badge/status-experimental-orange)](#limitations)
[![Version](https://img.shields.io/badge/version-1.0.0-2dd4bf)](https://github.com/IHLAMUR123/gta-vi-niko/releases)
[![License](https://img.shields.io/badge/license-MIT-2dd4bf)](LICENSE)
[![Languages](https://img.shields.io/badge/languages-8-2dd4bf)](#languages)

Applies a small, verified patch to the game's `packs.rpf` so that Niko's head, face, hair, beard, brows, lashes, eyes and teeth change. Clothing, wardrobe and save files are not touched.

## Screenshots

<p align="center">
  <img src="assets/screenshot-front.jpg" alt="Niko Bellic standing on a porch in GTA VI" width="820">
</p>

<p align="center">
  <img src="assets/screenshot-close.jpg" alt="Close-up of Niko Bellic's face in GTA VI" width="820">
</p>

<p align="center"><i>Taken in game with the patch installed. The clothing is the game's own; only the head, face and hair were replaced.</i></p>

<p align="center">
  <a href="assets/niko-demo.mp4"><img src="assets/preview.gif" alt="Niko Bellic turning his head in GTA VI" width="520"></a>
</p>

<p align="center"><i>A few seconds of the same session. Click the picture for the 12-second clip.</i></p>

## What changes

| Included | Not changed |
| --- | --- |
| Head and face | Clothing and outfit slots |
| Face skin | Wardrobe and outfit look IDs |
| Hair, beard, brows, lashes | Accessories |
| Eyes and teeth | Save files |
| | `victory.ini`, the launcher, cache and graphics settings |

Body skin and body mesh are not part of version 1.0.0.

## Languages

The installer runs in English, Turkish, Spanish, German, French, Portuguese (Brazil), Italian and Russian. The first time you run it, it asks for a language and remembers your choice. To choose again, delete `language.txt` from `%LOCALAPPDATA%\gta-vi-niko`.

The translations were written without a native-speaker review. If a message reads badly in your language, please open an issue.

## Requirements

- Windows 10 or Windows 11, 64-bit
- Windows PowerShell 5.1 (included with Windows)
- The clean GTA VI Xbox build v1.0.2.1, with `packs.rpf` matching the SHA-256 in [SUPPORTED.md](SUPPORTED.md)
- A game folder containing both `packs.rpf` and `game_scarlett_master.exe`
- At least 64 MB of free space on the game drive
- The game must be closed while the installer runs

The installer works with any runtime you use to launch the game. It does not read or change your launcher, VIctory settings, cache or save data.

## Install

1. Download this repository (**Code** > **Download ZIP**) and extract it anywhere.
2. Close the game.
3. Double-click `install.bat`.
4. Choose your game folder in the window that opens. It must contain `packs.rpf`.
5. Read the four steps on screen. Each one ends with `OK` or `FAIL`.
6. When you see `Installed.`, press any key and start the game with your usual launcher.

You can also drag the game folder onto `install.bat`.

What the installer does:

1. Finds the game folder.
2. Checks that `packs.rpf` is the clean v1.0.2.1 build.
3. Writes the 9 patch blocks (415,460 bytes in total).
4. Checks that the final archive matches the installed SHA-256.

If the final check fails, the installer restores the original bytes automatically.

## Check

Double-click `check.bat` and choose the game folder. It reads the archive and prints its state (`Clean`, `Installed` or `Unknown`) and how many patch blocks match. It never writes to the game.

## Uninstall

1. Close the game.
2. Double-click `uninstall.bat`.
3. Choose the same game folder.
4. Wait for `Uninstalled.`

The installer restores the original bytes of all 9 blocks and checks that the archive matches the clean build again.

## Messages you may see

| Message | Meaning | What to do |
| --- | --- | --- |
| `packs.rpf was not found in this folder.` | You selected a folder without the archive. | Select the folder that contains `packs.rpf`. |
| `packs.rpf size does not match the supported build.` | The archive is not the v1.0.2.1 build. | Check your game version. |
| `packs.rpf is locked. Close the game and try again.` | The game or another program has the file open. | Close the game and any tools that use the archive. |
| `Unsupported archive. Expected clean SHA ...` | The archive has the right size but different contents, for example after another mod or an update. | Verify your game files, then try again. The installer never changes an archive it does not recognize. |
| `Not enough free disk space.` | The game drive has less than about 33 MB free. | Free some space and try again. |
| `Archive contains unknown changes. No changes were made.` | `uninstall.bat` found bytes it does not recognize. | Nothing was changed. Verify your game files. |

If an installation was interrupted, run `install.bat` or `uninstall.bat` again. The installer first restores a known state, then continues.

Logs and the last known state are stored in `%LOCALAPPDATA%\gta-vi-niko`:

- `install.log`
- `state.json`

## Limitations

- This is an experimental mod. During development, the head, face, hair, beard, brows, lashes and eyes were checked in the game. Teeth were not checked yet. Please report anything that looks wrong.
- Only the exact v1.0.2.1 build is supported. Other versions are refused on purpose.
- Clothing is not changed, so outfits keep their original look.
- Installing over a file that another mod already changed is refused. Restore the clean game files first.

## Repository layout

```text
install.bat          Install entry point
uninstall.bat        Uninstall entry point
check.bat            Read-only status check
SUPPORTED.md         Supported build, hashes and scope
LICENSE              MIT license for the scripts and documentation
README.md            English documentation
README.tr.md         Turkish documentation
assets/
  logo.svg           Project logo (CC0)
  LICENSE            License for the logo
  social-preview.png Social preview image for GitHub
  screenshot-front.jpg  In-game screenshot, full view
  screenshot-close.jpg  In-game screenshot, close-up
  preview.gif        Animated preview used in this README
  niko-demo.mp4      12-second clip of the installed patch
payload/
  manifest.json      Archive hashes, patch boundaries and block hashes
  ranges.bin         The 9 patched blocks, original and patched bytes
tools/
  apply.ps1          Install, uninstall and check logic
  detect.ps1         Game folder, archive and disk checks
  verify.ps1         Manifest and payload validation
  ui.ps1             Console output
  lang/              Interface messages, one JSON file per language
  build_payload.py   Rebuilds the payload from two archives (maintainers)
```

## Maintainers

`tools/build_payload.py` rebuilds `payload/manifest.json` and `payload/ranges.bin` from a clean archive and a patched archive. It needs Python 3 and NumPy.

```text
python tools/build_payload.py --original <clean packs.rpf> --patched <patched packs.rpf> --out payload --gap 4096
```

Run the install and uninstall test on a copy of the clean archive after every payload change.

## Contact

Discord: `IHLAMUR_123`

For bugs and feature requests, open an issue on GitHub.

## Credits

Reference material used during development:

- [rorodev6/Mod-Characters](https://github.com/rorodev6/Mod-Characters) for character mod work.
- [Ahmet-Dedeler/awesome-gta6-reverse-engineering](https://github.com/Ahmet-Dedeler/awesome-gta6-reverse-engineering) for GTA VI reverse engineering notes.

These projects are not part of this installer and are not required to use it.

## License

- The scripts, tools and documentation are released under the [MIT License](LICENSE).
- The logo in `assets/` was created for this project and is released into the public domain under [CC0 1.0](assets/LICENSE).
- `payload/ranges.bin` contains bytes taken from the game's archive. The MIT License does not cover them, and they remain subject to the rights of the game's owners.

## Legal

This repository does not contain the game, the original archive or extracted game assets. The payload contains modified bytes from the game's archive, so use it only with a legally owned copy of the game. Do not use it online.

This project is not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.

## Donations

If you want to support the project, you can send crypto to one of the addresses below. Send only on the network shown; a transfer on a different network can be lost. Check the address in your wallet before you confirm.

**BNB Smart Chain (BEP-20)**

```text
0xA5e287d11ba5677606e0Ab9251efDc48C5D67e05
```

**Solana**

```text
CBwx1bpGdbvPNrCm25Jg46jv7SEJb9MDHNoqNEKj4jBu
```

**Bitcoin**

```text
bc1qhk85agcl5h3j84dxmqgyhx7067ppzhz99r834u
```
