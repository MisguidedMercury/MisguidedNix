{ pkgs, username, ... }:

{
  users.users.${username} = {
    isNormalUser = true;
    description = "Hunter Welch";
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
      "render"
      "input"
      "i2c" # Denial's DDC monitor brightness controls
      "kvm" # Android emulator for Flutter
      "adbusers"
    ];
    shell = pkgs.zsh;
    # Change it after first login with `passwd`.
    initialPassword = "chloe";
  };

  users.groups.adbusers = { };

  programs.zsh.enable = true;
  # Completions for system packages (home-manager handles the rest).
  environment.pathsToLink = [ "/share/zsh" ];
}
