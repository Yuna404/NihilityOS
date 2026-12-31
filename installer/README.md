# NihilityOS installer

A live USB drive (KDE Plasma) with a window that installs NihilityOS. It replaces the old `install.sh`.

## Try the window

```
nix run .#installer
```

Outside of the USB drive it is always a demo: the disks are invented and nothing is written.
The installer refuses to touch a real disk unless `/etc/nihility-live` exists, and only the USB drive has it.

## Make the USB drive

```
nix build .#iso
```

The image is in `result/iso/`. KDE's ISO Image Writer puts it on a USB drive, which erases that drive.
Or copy the image on a Ventoy drive, 1.1.19 or newer: older ones cannot start the recent NixOS.
Secure Boot must be off on the computer to install.

## The presets

| Name | What it brings |
| --- | --- |
| Ready to use | Umbriel, DMS, the Dux apps and every setting of NihilityOS |
| My way | The same apps, with their own settings (`dotfiles = false`) |
| From nothing | Umbriel, foot, fuzzel and tuigreet, written in the list of Nihility Store: they are replaced there (`shell = "none"`) |

The installed configuration is hidden in `~/.local/share/nihilityos` and only holds the settings its preset uses, the system comes from this repository. Another preset means installing again. The switch of Nihility Customisation changes the shell.

The bar and the menus are DMS or Noctalia (`shell` in `vars.nix`). "From nothing" can also have none, and its shell is in the list of Nihility Store like the rest.

Steam, LACT and OpenRGB are part of the system, in all three.

All three have the same tuning: CachyOS kernel, `scx_lavd` scheduler, zram, BBR3, `ntsync` (see `modules/system/`). A laptop only differs by its power saving.
This kernel is signed and refuses modules that are not, so VirtualBox's own modules don't work with it (KVM does).

## Folders

- `../template/` and `../config/`: what every computer gets in `~/.local/share/nihilityos`. The window only fills `vars.nix`.
- `scripts/nihility-install.sh`: does the work, without a window: `detect`, `config`, `plan`, `run`.
- `src/`, `qml/`: the window. The texts are in `qml/Tr.qml`, the colors of the cards in `qml/Brand.qml`.
- `nix/live.nix`: the USB drive.

The installation takes the newest NihilityOS online, even from an old USB drive. `NIHILITY_SOURCE=path:/a/folder` takes another one, to try it before it is online.

## The disk

- "Next to it" (`beside`): the size of NihilityOS is chosen with a slider. It takes the empty space first, then the system that is there gets smaller.
  - Windows (NTFS) and Linux (ext4, btrfs) can get smaller. Files first, then the edge of the partition, so a stop between the two loses nothing.
  - They always keep what they use, plus 10 % (at least 10 GB for Windows, 5 GB for Linux).
  - Refused: BitLocker, LUKS, a system that is asleep (Windows "fast startup" too), errors on the disk, btrfs on several disks, an MBR disk.
  - `nihility-install room <disk>` shows what can be taken, it only reads. The old partition table is saved in `/tmp/partitions-before.gpt` until the restart.
  - After a failure before the configuration is written, the new partitions are removed. The other system stays smaller.
- "Replace a system" (`replace`): takes the place of one system. A NihilityOS also gives its own boot partition, unless another system starts from it. The other partitions stay as they are.
- "Erase everything": the whole disk.
- Both make a 4 GB boot partition (`NIHILITY`) and a btrfs partition (`NihilityOS`: `@`, `@home`, `@nix`).
- btrfs is mounted with zstd compression before the first file is written, in every mode.
- "By hand": uses partitions that exist, and only these. They are made or resized in KDE's partition manager, opened from the same page.
  - System: always erased, becomes btrfs (`@`, `@nix`, and `@home` when there is no other /home).
  - Boot: 500 MB at least, on a GPT disk. A FAT one is kept with its files (the one of Windows works), an empty one is formatted.
  - /home (optional): kept, unless "Erase this /home too" is ticked. Take the same username to find your files. A hidden configuration that is already there becomes `nihilityos.before-<date>`, a `~/NixOS` is not touched.
  - Don't give it the boot partition of another NixOS that you keep: each NixOS removes the start menu lines of the other one.

## When it is cut

- A cut in the network: the installer waits for 20 minutes and goes on by itself.
- A failure, a power cut, a restart of the USB drive: the new partitions stay, with a note in `@nix/nihility-unfinished.json` (the answers, never the password). The window offers "Go on" (`resume <id>`), and what was downloaded is not downloaded again. "Start over" is `forget <id>`: in "Next to it" the two new partitions go away, unless another system started to use that boot partition.
- The boot files are written last: a disk that starts always has a whole system with its password.
- The note is ignored once the system was started.

The Wi-Fi of the USB drive is copied to the new system. To see these pages in the demo: `NIHILITY_DEMO="risks unfinished cut fail" nix run .#installer`.

`plan` shows the commands without running them. With `NIHILITY_TEST=1` only files used as disks (`losetup -fP disk.img`) are accepted, never a real disk.

## Limits

- UEFI and x86_64 only, 60 GB of free space at least, internet needed.
- No disk encryption, no Secure Boot.
