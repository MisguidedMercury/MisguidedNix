# Fonts:
# - Noto Sans / Serif: interface font for GTK, Qt and Wayle
# - Noto Sans CJK: Chinese / Japanese / Korean text
# - Noto Color Emoji: emoji everywhere
# - JetBrains Mono Nerd Font: terminal, Zed and the icon glyphs oh-my-zsh,
#   Starship and the Wayle bar use
{ pkgs, ... }:

{
  fonts = {
    # The default bundle (DejaVu, Liberation, FreeFont, Gyre, Unifont) isn't needed.
    enableDefaultPackages = false;

    packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      nerd-fonts.jetbrains-mono
    ];

    fontconfig.defaultFonts = {
      serif = [ "Noto Serif" ];
      sansSerif = [ "Noto Sans" ];
      monospace = [ "JetBrainsMono Nerd Font" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };
}
