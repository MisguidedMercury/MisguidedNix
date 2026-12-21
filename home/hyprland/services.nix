# Background services for the Hyprland session (all start with
# graphical-session.target, which UWSM brings up).
{ ... }:

{
  # Idle: dim -> lock at 5 min, screen off at 6, suspend at 30.
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
      };
      listener = [
        {
          timeout = 240;
          on-timeout = "brightnessctl -s set 10%";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 300;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 360;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        }
        {
          timeout = 1800;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };

  # Password prompts for apps that ask for admin rights.
  services.hyprpolkitagent.enable = true;

  # Clipboard history (SUPER+C).
  services.cliphist.enable = true;

  # Mount USB drives automatically, with a tray icon.
  services.udiskie = {
    enable = true;
    tray = "auto";
  };

  # Blue-light filter; Wayle's hyprsunset bar module turns it on and off.
  services.hyprsunset.enable = true;
}
