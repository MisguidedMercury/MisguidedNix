# Desktop helpers the keybinds use, and the wallpaper picker.
{ pkgs, config, ... }:

let
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";

  # SUPER+W: pick a wallpaper with fuzzel; Wayle sets it and re-themes.
  wallpaper-pick = pkgs.writeShellApplication {
    name = "wallpaper-pick";
    runtimeInputs = with pkgs; [
      findutils
      coreutils
      fuzzel
      libnotify
    ];
    text = ''
      dir="''${1:-${wallpaperDir}}"
      choice="$(find -L "$dir" -maxdepth 2 -type f \
        \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
        -printf '%P\n' 2>/dev/null | sort | fuzzel --dmenu --prompt='wallpaper  ')" || exit 0
      [ -n "$choice" ] || exit 0
      wayle wallpaper set "$dir/$choice"
      notify-send -i preferences-desktop-wallpaper "Wallpaper" "$choice"
    '';
  };
in
{
  home.packages = with pkgs; [
    wallpaper-pick
    hyprpicker # colour picker (SUPER+SHIFT+C)
    hyprshot # screenshots (Print)
    satty # screenshot annotation
    wlogout # power menu (SUPER+Escape)
    bemoji # emoji picker (SUPER+.)
    wl-clipboard
    cliphist
    brightnessctl
    playerctl
    libnotify
    hyprsunset
    nwg-look # GTK settings GUI, if you want to try themes live
  ];

  # bemoji uses fuzzel as its picker.
  home.sessionVariables.BEMOJI_PICKER_CMD = "fuzzel --dmenu";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
  home.file."Pictures/Screenshots/.keep".text = "";
}
