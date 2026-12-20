# Only what Denial and the tools here use:
# - Noto Sans: Denial's interface font (its Flutter shell asks fontconfig for it)
# - Source Han Sans: Denial's CJK fallback (added by Denial's own module)
# - Noto Color Emoji: Denial depends on it for emoji
# - JetBrains Mono Nerd Font: the font Denial's SDK ships for monospace, with
#   the icon glyphs oh-my-zsh/starship use; Zed and Kitty use it too
{ pkgs, ... }:

{
  fonts = {
    # The default bundle (DejaVu, Liberation, FreeFont, Gyre, Unifont) isn't needed.
    enableDefaultPackages = false;

    packages = with pkgs; [
      noto-fonts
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
