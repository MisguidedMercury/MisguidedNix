# GNOME Keyring as the Secret Service: saves passwords and logins for Zed,
# git (non-GitHub remotes), browsers, Discord, NetworkManager and more.
# It unlocks with your login password at the greetd prompt.
# Seahorse ("Passwords and Keys") browses and edits what it stores.
{ ... }:

{
  services.gnome.gnome-keyring.enable = true;
  programs.seahorse.enable = true;

  security.pam.services = {
    greetd.enableGnomeKeyring = true;
    login.enableGnomeKeyring = true;
  };
}
