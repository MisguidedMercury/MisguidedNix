# MisguidedNix

Hunter's NixOS configuration: one flake, two machines, on **nixos-unstable**
with **Hyprland** and the **Wayle** shell. Everything, including the desktop,
theme and shell, is configured in Nix.

| Host | Hardware | GPU module |
| --- | --- | --- |
| `Midra` (formerly Radahn) | Intel CPU + RTX 3050 Ti Laptop | `hosts/Midra/nvidia.nix` |
| `Malenia` | AMD CPU + Intel Arc B570 | `hosts/Malenia/intel-arc.nix` |

User `mercury`, repo at `~/Projects/MisguidedNix`.

## Layout

```
flake.nix               inputs (nixpkgs unstable, home-manager, disko, droidloom), hosts, installer, dev shell
hosts/common/           shared system config
  base.nix              boot, locale, Nix (latest), nh, gc
  user.nix              the mercury account
  hyprland.nix          Hyprland (UWSM session), hyprlock PAM, portals, power/Bluetooth
  greeter.nix           ReGreet login screen (dark, rounded; wallpaper from Wallpapers/greeter.jpg)
  desktop.nix           audio, Steam, apps, default applications (Zed for text)
  fonts.nix             Noto, Noto CJK, Noto Emoji, JetBrains Mono Nerd Font
  keyring.nix           GNOME Keyring + Seahorse for saved passwords and logins
  development.nix       nix-ld for prebuilt toolchains (Flutter, Android SDK)
  disko.nix             shared disk layout (GPT, ESP, Btrfs subvolumes; optional LUKS)
hosts/<Host>/           hardware-configuration.nix, GPU module, disko.nix (disk device)
home/                   home-manager for mercury
  shell.nix             zsh + oh-my-zsh, Starship, aliases, eza/bat/zoxide/fzf/direnv
  git.nix               git identity, gh, keyring credential helper
  zed.nix               Zed (default editor) with Rust, Dart/Flutter, Nix and Lua LSPs
  development.nix       rustup, Flutter, Android Studio, Nix tools
  hyprland/
    hyprland.nix        Hyprland user config + plugins (Lua config, files in lua/)
    lua/                general, binds, window rules, plugin settings, theme loader
    wayle.nix           Wayle bar, notifications, OSD, wallpaper engine
    theming.nix         matugen templates, GTK/Qt, cursor, Kitty, Fuzzel, hyprlock
    templates/          matugen templates (Hyprland, Kitty, GTK, Fuzzel, hyprlock colours)
    services.nix        hypridle, polkit agent, clipboard history, udiskie, hyprsunset
    apps.nix            wallpaper-pick, screenshots, colour picker, logout menu, emoji picker
shells/flutter.nix      `nix develop .#flutter`: Flutter Linux desktop builds
scripts/install.sh      the installer behind `nix run .#install`
Wallpapers/             linked to ~/Pictures/Wallpapers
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
the host and copies this repo to `/home/mercury/Projects/MisguidedNix`. At the
login screen pick **Hyprland (uwsm-managed)** (ReGreet remembers it), log in as `mercury` with the
default password and change it with `passwd`.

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
| `hypr-reload` / `hypr-log` | reload Hyprland / its session log |
| `wayle-restart` / `wayle-log` | restart Wayle / its log |
| `wall` / `wall-next` | pick a wallpaper / next wallpaper |

## Desktop

**Keys** (`SUPER` is the Windows key; all in `home/hyprland/lua/binds.lua`)

| Keys | Does |
| --- | --- |
| `SUPER + Return` / `E` / `B` / `Z` | Kitty / Files / Firefox / Zed |
| `SUPER + Space` | app launcher (Fuzzel) |
| `SUPER + C` / `SUPER + .` | clipboard history / emoji picker |
| `SUPER + Q` / `V` / `F` / `SHIFT + F` | close / float / fullscreen / maximize |
| `SUPER + Tab` | workspace overview (Hyprspace plugin) |
| `SUPER + arrows` (`+ SHIFT` / `+ CTRL`) | focus (move / resize) windows |
| `SUPER + 1..0` (`+ SHIFT`) | go to (move window to) workspace |
| `SUPER + S` | scratchpad |
| `SUPER + W` / `SHIFT + W` | pick wallpaper / next wallpaper |
| `SUPER + ,` | Wayle settings |
| `SUPER + SHIFT + C` | colour picker |
| `Print` / `SHIFT + Print` / `SUPER + Print` | region (annotate in Satty) / screen / window screenshot |
| `SUPER + L` / `SUPER + Esc` / `SUPER + SHIFT + Esc` | lock / logout menu / leave Hyprland |

**Theming follows the wallpaper.** Changing the wallpaper (`SUPER + W`, Wayle's
settings, or `wayle wallpaper set <file>`) makes Wayle run matugen, which
recolours Wayle, Hyprland borders and the overview, Kitty, GTK 3/4 apps,
Fuzzel and the lock screen. To change what gets coloured, edit
`home/hyprland/templates/` and `theming.nix`.

**Settings live in Nix.** Wayle's defaults are in `home/hyprland/wayle.nix`.
Anything changed in Wayle's settings window is saved to
`~/.config/wayle/runtime.toml` and overrides the Nix file; copy settings you
want to keep into `wayle.nix` and delete `runtime.toml`.

**Plugins.** Hyprspace (overview) and dynamic cursors are on. Every Hyprland
plugin in nixpkgs is listed in `home/hyprland/hyprland.nix`; uncomment one,
add its settings to `lua/plugins.lua`, and run `update`.

## Notes

- **NVIDIA (Midra, RTX 3050 Ti Laptop):** newest driver, open kernel modules,
  PRIME offload. The Intel iGPU runs the desktop; start a game or app on the
  NVIDIA GPU with `nvidia-offload <app>` (Steam: `nvidia-offload %command%`).
  The bus IDs in `nvidia.nix` are the common ones; check them with `lspci`.
- **Intel Arc (Malenia, B570):** Battlemage on the `xe` driver.
- **Droidloom:** Google Play is off. Set `programs.droidloom.gapps = true`
  before Android first starts if you want it.
- **stateVersion** is `26.11` because hosts are installed fresh with the
  installer. Don't change it on an installed machine.
