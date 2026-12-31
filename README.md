<p align="center"><img src="docs/logo.svg" width="112" alt=""></p>

# NihilityOS

A NixOS made for games, ready after one installation: CachyOS kernel, Steam, the drivers of your graphics card, and [the Nihility apps](https://github.com/Yuna404/NihilityCenter) to manage everything from a window.

A young project, tried on very few computers. Copy your files somewhere else before you install it.

## The Profiles

The system is the same in all three, only the desktop changes. The bar and the menus are [DMS](https://github.com/duxlabs-dev/dux-shell) or Noctalia, as you like.

| Name | What it brings |
| --- | --- |
| Ready to use | Umbriel, the bar you chose, the Dux apps and every setting of NihilityOS |
| My way | The same apps, with their own settings |
| From nothing | Umbriel, foot, fuzzel and tuigreet, with or without a bar: you can replace them all in Nihility Store |

## Install

You need a computer with UEFI, 60 GB of free space and internet. Secure Boot must be off.

```
nix build github:Yuna404/NihilityOS#iso
```

The image is in `result/iso/`. Write it on a USB drive with KDE's ISO Image Writer, which erases that drive, or copy it on a Ventoy drive (1.1.19 or newer). Start the computer on it: a window asks the questions.

[installer/README.md](installer/README.md) explains the disk choices.

## Two Folders

This repository is the system. Your computer only has a small hidden folder, `~/.local/share/nihilityos`. Nihility Center takes care of it:

| File | What it is |
| --- | --- |
| `flake.nix` | The address of this repository |
| `flake.lock` | The version you have |
| `vars.nix` | Your choices: name, language, keyboard, graphics card, bar |
| `nihility-center.json` | Your apps, written by Nihility Center |
| `user.nix` | Your own Nix, for what Nihility Center cannot do |
| `hardware-configuration.nix` | Your disks |
| `config/` | The settings of your desktop, copied once during the installation |

## Updates

In Nihility Center: Updates. Or in a terminal:

```
nix flake update nihilityos --flake ~/.local/share/nihilityos
nh os switch
```

An update only changes `flake.lock`. Your other files are never touched, so new settings of `config/` do not come with it either.

## For Whoever Publishes

There is one branch, `main`. What is pushed there is what everybody gets, so try it first.

1. `nix flake update`, then try it on a computer: `nh os test -- --override-input nihilityos path:/the/folder`.
2. Add what is new at the top of `CHANGELOG.md`. `## ` starts a version, `- ` a line. The titles must be different from each other.
   Add the English text in `CHANGELOG.en.md`: the same `## ` title, copied as it is, then the English title after `### `. A version that is missing there is shown in French.
3. Push to another branch first and wait for the "Cache" action: it builds our packages once, so nobody compiles them.
4. Push to `main`. Nihility Center shows it to everyone.

The computers already installed keep their old files, so:

- A new choice of `vars.nix` needs a value in `template/vars.nix`: it is the one of the computers that do not have it.
- Never rename or remove a choice of `vars.nix`, a file of `modules/gpu/`, or `pkgs.flakes.ardia`: someone's files use them.
- Push a new `nix-cachyos-kernel` often: its cache only keeps the newest kernels. When ours is gone, Nihility Center takes the newest one, that nobody tried with the rest.

| Folder | What it has |
| --- | --- |
| `modules/`, `home/` | The system, and the apps and links of the user |
| `pkgs/`, `scripts/` | Our own tools |
| `assets/` | The boot animation |
| `config/` | The settings that the installer copies |
| `template/` | The small folder of each computer |
| `installer/` | The window, the script and the USB drive |

## Licence

GPL-3.0-or-later. The picture of Acheron in the installer belongs to HoYoverse: this is an unofficial fan project, and the picture is not under this licence.
