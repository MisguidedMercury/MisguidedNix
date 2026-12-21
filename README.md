# MisguidedNix

Hunter's NixOS configuration: one flake, two machines, on **nixos-unstable**,
with **MisguidedMango**: the Mango tiling Wayland compositor under a
Quickshell bar, themed from the wallpaper.

| Host | Hardware | GPU module |
| --- | --- | --- |
| `Midra` (formerly Radahn) | Intel CPU + RTX 3050 Ti Laptop | `hosts/Midra/nvidia.nix` |
| `Malenia` | AMD CPU + Intel Arc B570 | `hosts/Malenia/intel-arc.nix` |

User `mercury`, repo at `~/Projects/MisguidedNix`.

## Layout

```
flake.nix               inputs (nixpkgs unstable, home-manager, disko), hosts, installer, dev shells
hosts/common/           shared system config
  base.nix              boot, locale, Nix (latest), nh, gc
  user.nix              the mercury account
  mango.nix             Mango (pinned 0.14.4), its login session, portals, Thunar, services the bar reads
  greeter.nix           ReGreet login screen (dark, rounded; wallpaper from Wallpapers/greeter.jpg)
  desktop.nix           audio, Steam, apps, default applications (Zed for text)
  fonts.nix             Inter, RobotoMono Nerd Font, Font Awesome, Noto, JetBrains Mono Nerd Font
  keyring.nix           GNOME Keyring + Seahorse for saved passwords and logins
  build-cache.nix       Midra serves its Nix store (Harmonia) so Malenia downloads instead of compiling
  development.nix       nix-ld for prebuilt toolchains (Flutter, Android SDK)
  disko.nix             shared disk layout (GPT, ESP, Btrfs subvolumes; optional LUKS)
hosts/<Host>/           hardware-configuration.nix, GPU module, disko.nix (disk device)
home/                   home-manager for mercury
  mango.nix             links mango/ into place, the desktop's packages, GTK/icon themes, first-run setup
  shell.nix             zsh + oh-my-zsh, Starship, aliases, eza/bat/zoxide/fzf/direnv
  git.nix               git identity, gh, keyring credential helper
  zed.nix               Zed (default editor) with Rust, Dart/Flutter, Nix and QML language servers
  development.nix       rustup, Flutter, Android Studio, Nix tools
mango/                  the MisguidedMango desktop (see below)
  config/               -> ~/.config/mango: keybinds, window rules, autostart, env, local overrides
  share/                -> ~/.local/share/mango: the Quickshell bar, scripts, rofi/dunst/kitty, themes
  state/                first-run copies of the generated palette files (~/.local/state/mango)
  QUICKSTART.md         the keys on one page
pkgs/
  mango-0.14.nix        Mango 0.14.4 on wlroots 0.19 + scenefx 0.4.1, patched to 12 tags
  mango-palette.py      wallpaper -> 24-color palette (matugen) for the theming scripts
shells/quickshell.nix   `nix develop .#quickshell`: Quickshell + qmlls/qmllint/qmlformat
shells/flutter.nix      `nix develop .#flutter`: Flutter Linux desktop builds
scripts/install.sh      the installer behind `nix run .#install`
Wallpapers/             linked to ~/Pictures/Wallpapers and ~/.config/mango/wallpaper
```

## Installing a host

Boot the NixOS minimal ISO in UEFI mode, connect to the network, then:

```sh
git clone https://github.com/MisguidedMercury/MisguidedNix
cd MisguidedNix
lsblk                                   # check the disk in hosts/<Host>/disko.nix
sudo nix --extra-experimental-features 'nix-command flakes' run .#install -- Midra   # or Malenia
```

The installer **wipes the disk** named in `hosts/<Host>/disko.nix`, installs
the host and copies this repo to `/home/mercury/Projects/MisguidedNix`. Pick
**Mango** at the login screen, log in as `mercury` with the default password
and change it with `passwd`.

Disks are not encrypted. To encrypt one (LUKS with TPM unlock), set
`encrypt = true` in `hosts/<Host>/disko.nix` before installing.

## Everyday commands

| Alias | Does |
| --- | --- |
| `update` | rebuild and switch (`nh os switch`) |
| `upgrade` | update all flake inputs, then rebuild |
| `rebuild-test` / `rebuild-boot` | try a build / apply it at next boot |
| `cleanup` | keep the last 5 generations, delete the rest |
| `nixcfg` / `nixedit` | cd into / open this repo in Zed |
| `mango-check` | check the Mango config for mistakes (`mango -p`) |
| `mango-reload` | reload Mango's config (also Super + Shift + r) |
| `bar-restart` / `bar-log` | restart the Quickshell bar / show its log |
| `mango-dev` | open `mango/` in Zed |

## MisguidedMango

**Keys:** Super is the mod key. `Super + /` opens the settings panel on its
Keybinds tab, `Super + Space` the app launcher, `Super + Return` a terminal.
The full list is in [mango/QUICKSTART.md](mango/QUICKSTART.md) and in
`mango/config/keybinds.conf`.

**How it's wired:** `home/mango.nix` links `mango/config` to
`~/.config/mango` and `mango/share` to `~/.local/share/mango`, straight into
this checkout (not the Nix store). The settings panel edits keybinds, window
rules and layout settings in place, so what you change on the desktop shows
up as `git diff` here: commit what you want to keep. Generated files (the
palette from the wallpaper, kitty colors, the bar's own settings) live in
`~/.local/state/mango` and aren't tracked.

**Theming:** `Super + Shift + p` opens the wallpaper picker (the folder is
`Wallpapers/`). Picking an image runs `mango-palette` (matugen) and recolors
the bar, rofi, dunst, kitty, GTK (a recolored Orchis), the Colloid icon
variant and Mango's borders. Or keep the picture and pick a designed
palette: Nord, Gruvbox, Everforest, Catppuccin Mocha, Tokyo Night, Rosé Pine
(`mango/share/themes/palettes.conf`; add your own blocks there).

**Monitors:** `mango/config/local.conf` sets Midra's panel (`eDP-1`, 120 Hz,
0.8 scale) and Malenia's monitor (165 Hz). The Displays tab in the settings
panel can override them.

**Updates:** the bar shows how many flake inputs moved upstream. Clicking it
(or "Update system" in `Super + Shift + m`) runs `nh os switch --update
--ask`; "Pull MisguidedNix" pulls this repo and rebuilds.

### Working on the bar (Quickshell)

```sh
cd ~/Projects/MisguidedNix/mango
direnv allow          # once: loads `nix develop ..#quickshell`
zeditor .
```

- The running bar is `mango/share/quickshell` in this checkout; Quickshell
  reloads it the moment a `.qml` file is saved. `bar-log` shows errors,
  `bar-restart` starts it fresh.
- Entry points: `shell.qml` (windows and IPC), `Bar.qml` (which modules sit
  where), `Theme.qml` (colors, sizes, fonts), `Wm.qml` (Mango state over
  `mmsg`), one file per module/popup. `share/quickshell/README.md` maps them.
- Zed's QML support uses `qmlls`. Quickshell writes a `.qmlls.ini` beside
  `shell.qml` (git-ignored) so it knows Quickshell's types;
  `QML_IMPORT_PATH` from the dev shell covers `qmllint`.
- `qmllint Foo.qml` / `qmlformat -i Foo.qml` in the dev shell; `shellcheck`
  for `share/scripts/*`.
- To try a copy without touching the running bar: `qs -p ./share/quickshell`.

### Mango version

Mango is pinned to **0.14.4** (`pkgs/mango-0.14.nix`), the release this
config, the bar and its IPC calls were written for. nixpkgs has 0.19, which
renamed most config keywords (`exec-once`, `windowrule`, `tagrule`,
`gappih`/`gappov`, `borderpx`, `focuscolor`/`bordercolor`/`urgentcolor`,
`shadowscolor`, `rootcolor`, `sloppyfocus`, `numlockon`,
`disable_while_typing`, `default_mfact`, `layerrule`) and the options the bar
sets with `mmsg dispatch setoption,...`. Moving to 0.19 means updating those
in `mango/` (check with `mango -p`) and in `Wm.qml` / `LayoutTweaks.qml`,
then dropping the pin for `pkgs.mango`.

### License

The desktop in `mango/` is derived from a GPL-2.0 project; its license is
in [mango/LICENSE](mango/LICENSE) and still applies to those files.

## Notes

- **NVIDIA (Midra, RTX 3050 Ti Laptop):** newest driver, open kernel modules,
  PRIME offload. The Intel iGPU runs the desktop; start a game or app on the
  NVIDIA GPU with `nvidia-offload <app>` (Steam: `nvidia-offload %command%`).
  The bus IDs in `nvidia.nix` are the common ones; check them with `lspci`.
- **Intel Arc (Malenia, B570):** Battlemage on the `xe` driver.
- **Build sharing (Midra → Malenia):** Midra serves its Nix store on port
  5000. After its first boot with this config, run `cache-key-publish` on
  Midra, then commit and push `hosts/Midra/cache-key.pub`. From then on
  Malenia pulls from `http://midra.local:5000` whenever Midra is on. For a
  fresh Malenia install, run the installer with
  `MIDRA_CACHE=http://<Midra's IP>:5000`.
- **stateVersion** is `26.11` because hosts are installed fresh with the
  installer. Don't change it on an installed machine.
