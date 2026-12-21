# Only what the desktop and the tools here use:
# - Inter: the bar's and popups' text
# - RobotoMono Nerd Font: the bar's icons and numbers, and Kitty
# - Font Awesome: icons in rofi and dunst
# - Noto Sans / Noto Color Emoji: general text and emoji fallback
# - JetBrains Mono Nerd Font: Zed, with the glyphs oh-my-zsh/starship use
{ pkgs, ... }:

{
  fonts = {
    # The default bundle (DejaVu, Liberation, FreeFont, Gyre, Unifont) isn't needed.
    enableDefaultPackages = false;

    packages = with pkgs; [
      inter
      nerd-fonts.roboto-mono
      font-awesome
      noto-fonts
      noto-fonts-color-emoji
      nerd-fonts.jetbrains-mono
    ];

    fontconfig.defaultFonts = {
      serif = [ "Noto Serif" ];
      sansSerif = [
        "Inter"
        "Noto Sans"
      ];
      monospace = [ "JetBrainsMono Nerd Font" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };
}
