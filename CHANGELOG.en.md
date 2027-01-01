# What is new in NihilityOS

## Janvier 2027 : mises à jour téléchargées à l'avance et Nihility Store plus clair
### January 2027: updates downloaded in advance and a clearer Nihility Store
- Updates can be downloaded in advance, never during a game: when you click, only the installation is left. It is off by default: the choice is in the gear of Nihility Center. It takes up to 10 GB meanwhile.
- Nihility Store: one card for each application, even when it exists in several places, with the recommended source.
- With Noctalia: if the screen turns off while the computer asks for your password, you can try again. Before, the window never came back.
- The installer tells you to save your BitLocker key before turning Secure Boot off, if you have Windows.
- 150 MB less on the disk: the web documentation of the packages is no longer installed. The `man` pages stay.

## 1er janvier 2027 : « Bonne nuit », filet de sécurité au démarrage et installations plus sûres
### January 1, 2027: "Good night", a start rescue and safer installations
- Nihility Gaming: the "My year" page puts your Steam play time on one picture to share. The hours count from the beginning, not only this year.
- "Good night", in the launcher: the computer finishes your Steam downloads, then turns off or goes to sleep. It also waits for the end of an update. In the last minute, any key stops it.
- Start rescue: a version that misses the login screen three times is left aside, and the computer starts another one by itself. It is off by default: put `bootRescue = true;` in vars.nix to turn it on.
- The installer has a small game around the black hole to pass the time, and real photos of DMS and Noctalia to help you choose.
- If an installation fails, a code to scan with your phone prepares your request for help. It only holds the step, the kind of failure and your graphics card.
- A small boot partition that is full no longer blocks the updates: the oldest versions leave the start menu. The one you use always stays.
- Nihility Store: an installation goes on even if you close the window. Without internet, the page tells you what to do and keeps a Try again button.
- Nihility Customisation: a full look comes back whole, with the folders of DMS.
- Nihility Center: the clean-up no longer offers to delete the data of an application you still use. Mail, passwords and wallets are never ticked in advance.
- "Copy the report" hides more private information, without hiding the error.
- The installer can go on with an installation that was cut, without downloading everything again. It waits for the internet to come back and keeps your Wi-Fi.
- The installer warns you before it starts: Secure Boot, battery, little memory. It also shows the time left.
- On a small screen, the bar no longer hides the top of the Nihility apps. This is for new installations.
- With DMS, the computer asks for your password when it wakes up, as with Noctalia. This is for new installations: otherwise, turn it on in the settings of DMS, lock screen.
- The keyboard no longer turns into a QWERTY one when the wallpaper changes while the computer is very busy.
- With Noctalia: the bar stays open when the memory is full, and the file search of DMS no longer runs for nothing.
- NVIDIA with Noctalia: when the card crashes and is repaired, the computer no longer restarts for nothing.
- Crash traces really fit in 500 MB, and a small tool no longer crashes silently at every start.

## 31 décembre 2026 : dossiers aux couleurs avec Noctalia et mises à jour plus rapides
### December 31, 2026: folders in color with Noctalia, and faster updates
- The box "Folders in the colors of the wallpaper" of Nihility Customisation now works with Noctalia too. Your folders change with each wallpaper, and between dark and light.
- It works with Papirus, Breeze, Adwaita, Tela and Colloid. The other themes keep their colors, and the page tells you.
- Full looks keep this choice with Noctalia too.
- Our applications and DMS now come already built. Your computer downloads them instead of compiling them, starting with the update after this one.

## 31 décembre 2026 : erreurs en clair, looks complets, réglages par jeu et limite de versions
### December 31, 2026: clear errors, full looks, settings per game and a limit on versions
- When an installation or an update fails, our applications say why in simple words, and what to do. A mistake in your configuration is shown with its file and line.
- "Copy the report" prepares a text to ask for help: the error, the versions and your graphics card. Your name and your home folder are taken out. Read it before you send it.
- Nihility Center, Updates page: choose how many versions stay at most (3, 5, 10 or all). The oldest ones leave by themselves; the one in use and the one before always stay.
- A small message tells you when an update is available, only once for each version. A click opens the page. Turn it off from the message or from the gear.
- Nihility Gaming: a Games page shows your Steam games with their banner. Click a game to give it its own preset or FPS limit, without touching anything in Steam. It works with Proton Wineland.
- On a desktop computer, the performance mode can now turn on only in game: Nihility Gaming, Presets, Power of the PC. If you change nothing, it stays on all the time, as before.
- Nihility Customisation: a Folders page. Choose the theme of the folders and icons of your whole PC, with a preview of each. Twelve more install in one click.
- With DMS, a box gives the folders the colors of the wallpaper. Your choice stays when you go from DMS to Noctalia.
- Nihility Customisation: a Full looks page. Give your look a name (wallpaper, colors, folders, cursor, spaces and animations), put it back in one click, or return to the one before.
- Share a look as a file: your friend opens it in the same page. Your screens, shortcuts and apps are not in it, and the file cannot run anything.
- A look made with DMS also opens with Noctalia, and the same between Umbriel and Niri: what you do not have is left out, and the page tells you.
- Sound: 48 kHz by default, so fewer conversions. Music at 44.1 or 96 kHz keeps its real format when nothing else plays.
- When an application crashes, NihilityOS keeps a trace on your computer, 500 MB at most and for two weeks. It helps to find bugs.

## 31 décembre 2026 : DMS ou Noctalia, Nihility Hello, applis par défaut et cache graphique
### December 31, 2026: DMS or Noctalia, Nihility Hello, default apps and graphics cache
- Nihility Customisation: a DMS / Noctalia button under the name of the application. It changes the bar, the menus, the login screen and the shortcuts, then you restart the computer.
- Your DMS settings and your Noctalia settings are both kept: you find them again when you come back.
- With Noctalia, the file manager is now Luciole, by the same team. It takes the colors of the wallpaper, and also opens and saves files in the other applications.
- Already on Noctalia? Luciole replaces Dux Files with this update. If you had chosen another file manager, it stays.
- A new application, Nihility Hello: it opens at the first start of a new installation. It sets the main keys (launcher, terminal, files, browser...), then lets you try them one by one.
- If NihilityOS is already installed, it does not open by itself: it is in the launcher.
- Nihility Center: a Default apps page. Choose what opens your pictures, videos, PDFs..., or go extension by extension.
- Nihility Gaming: a Graphics cache page shows the room taken by the shaders of your graphics card and of each game of Steam, and a button empties them. Your games will stutter while they make them again.
- The cards, the popups and the menus of our applications let a little of the wallpaper show, blurred. The more transparency you set in the gear, the more it shows; at 0 %, everything stays solid.
- The menus no longer go past the edge of the window.

## 31 décembre 2026 : des Proton toujours à jour
### December 31, 2026: Protons always up to date
- Nihility Gaming: "Latest version" installs the newest Proton, in the build that you choose (v3 for example). You choose it once in Steam, and it updates by itself when Nihility Gaming opens.
- The big Install button now takes the chosen build, not always the normal one.
- TwintailLauncher also finds the Protons installed there, without taking more room.

## 31 décembre 2026 : Nihility Gaming
### December 31, 2026: Nihility Gaming
- A new application, Nihility Gaming. Proton page: download, update or delete Proton Wineland (the one we recommend), CachyOS, GE and a few others. Steam, Heroic and Lutris find them by themselves.
- Presets page: our settings for your graphics card, to paste in a game or to turn on everywhere, with Proton Wineland.
- A limit of FPS and a main screen for all the games started with Proton Wineland.
- Variables page: what each one is for, in plain words, sorted by problem.

## 31 décembre 2026 : retour à une ancienne version et trou noir au démarrage
### December 31, 2026: back to an older version, and a black hole at boot
- Updates page: the "Versions" box shows the versions of your system that are kept. One button goes back to any of them, and "Restart to finish" shows when it is needed.
- The old versions are deleted from there too. Storage only keeps a button to it.
- The console has the colors of your terminal.
- The windows and menus of our applications are see-through and blurred.
- When the computer starts and stops, an animated black hole takes the place of the lines of text. The menu of 5 seconds does not change. Escape shows the text.

## 31 décembre 2026 : animations réparées et Matugen avec Noctalia
### December 31, 2026: animations repaired, and Matugen with Noctalia
- Animations: Umbriel no longer says that the configuration is invalid. An old file is cleaned at the next change on the Animations page.
- Screenshots: a button to choose the folder. The shortcuts of DMS follow it.
- Screens: the settings are also kept with "From nothing".
- Small window: texts are no longer squeezed.
- With Noctalia, the Matugen page now shows the whole list, with a search, to turn each application on or off. It is the same list as in the settings of Noctalia.
- With Noctalia, an old color file is replaced without a copy. The page says so first.
- Applications that are not installed yet show their real icon, fetched online when there is one.

## 31 décembre 2026 : la page Matugen et des réparations
### December 31, 2026: the Matugen page and repairs
- Nihility Customisation: new Matugen page, under Animations. Choose an application and its colors follow the wallpaper, with 132 templates under DankMaterialShell. With Noctalia, a button opens its own page of templates.
- Nothing is turned on by itself. The scripts of a template are announced first, and the old color file comes back when you turn it off.
- The "home-manager" error at the end of the updates is repaired. It came when DMS changed the icons, and it kept your files from being updated.
- When an application replaces one of our files, its own is kept with `.hm-bak` at the end of the name, and blocks nothing any more.
- "From nothing": Alt+Tab works on new installations.

## 31 décembre 2026 : Nihility Customisation plus simple
### December 31, 2026: a simpler Nihility Customisation
- A window rule can have several applications, with their names and icons.
- New Animations page: the speed and the style of the movements, in place of "All settings".
- Preview of the mouse pointers, those of `~/.icons` included.
- Shortcuts sorted by theme, in simple words.
- Icons in Startup, and screen scale down to 50%.

## 31 décembre 2026 : Nihility Center devient trois applis
### December 31, 2026: Nihility Center becomes three applications
- Nihility Store: find and install applications, flakes, AppImages, services and desktops.
- Nihility Center: updates, backups, disk space and the state of the system.
- Nihility Customisation: the settings of Niri and Umbriel, screens included.
- They come by themselves with this update. Your applications, settings and shortcuts do not change, and each one can open the others.

## 31 décembre 2026 : régler Niri et Umbriel
### December 31, 2026: settings for Niri and Umbriel
- Nihility Center: new category named after the running compositor, Niri or Umbriel. It sets the look, windows, window rules, keyboard and mouse, shortcuts, startup, screens, and all the other settings. Each change is checked by the compositor and can be undone.
- Umbriel: the wallpaper is blurred behind Nihility Center on new installations. On a computer already installed, a button of the Look page turns it on.
- The news is shown in the language of Nihility Center.

## 31 décembre 2026 : la page Écrans
### December 31, 2026: the Screens page
- Nihility Center: new Screens page for Niri and Umbriel (resolution, refresh rate, scale, rotation, position, VRR, and HDR on Umbriel). A setting is tried for 15 seconds, then goes back by itself without an answer.
- During the installation, Windows is added to the boot menu.

## 31 décembre 2026
### December 31, 2026
- First version.
