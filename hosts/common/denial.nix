# Denial (https://github.com/denialwm/denial), its login and its apps.
#
# Denial's binary cache currently has no prebuilt Flutter engine for recent
# Denial releases, so the first build compiles it from source: hours of CPU
# time and ~64 GiB of scratch space, which a live USB doesn't have. Fresh
# installs therefore use the `<Host>-bootstrap` configuration
# (misguided.denial.enable = false), which boots into KDE Plasma instead.
# After the first boot, `update` builds the full config, Denial included,
# on the real disk.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.misguided.denial;
in
{
  options.misguided.denial.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Use Denial as the desktop. When false, KDE Plasma is installed instead (for bootstrapping).";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      # Denial's compositor runs its Rust test suite while building, and one
      # timing test (cpu_scheduling::game::tests::this_thread_counts_its_cycles)
      # fails inside the Nix build sandbox. Build Denial without its tests.
      # mkOrder 2000 puts this after Denial's own overlay (mkAfter is 1500).
      nixpkgs.overlays = lib.mkOrder 2000 [
        (final: prev: {
          denial = prev.denial.override {
            callPackage =
              fn: args:
              let
                drv = final.callPackage fn args;
                skipTests = builtins.elem (baseNameOf (toString fn)) [
                  "compositor.nix"
                  "settings.nix"
                ];
              in
              if skipTests then drv.overrideAttrs { doCheck = false; } else drv;
          };
        })
      ];

      programs.denial = {
        enable = true;
        # Plugin Manager: Settings -> Plugins, or `denial-plugins` in a terminal.
        plugins.enable = true;
      };

      # Android apps in native Wayland windows. On Midra (NVIDIA) this renders
      # through GPU forwarding and the module loads its dma-heap helper itself.
      programs.droidloom = {
        enable = true;
        # Google Play must be chosen before Android first starts. Flip this on
        # before the first `droidloomctl` run if you want the Play Store.
        gapps = false;
      };

      # Denial's module doesn't pick a display manager. greetd is the one Denial
      # validates on NixOS; tuigreet lists Denial (and nothing else is installed).
      services.greetd = {
        enable = true;
        settings.default_session = {
          user = "greeter";
          command = builtins.concatStringsSep " " [
            "${pkgs.tuigreet}/bin/tuigreet"
            "--time"
            "--asterisks"
            "--remember"
            "--remember-session"
            "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
          ];
        };
      };
    })

    (lib.mkIf (!cfg.enable) {
      # Temporary desktop until Denial is built (see the note at the top).
      services.desktopManager.plasma6.enable = true;
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
      };
      security.pam.services.sddm.enableGnomeKeyring = true;
    })

    {
      nix.settings = {
        substituters = [ "https://denial.cachix.org" ];
        trusted-public-keys = [
          "denial.cachix.org-1:wd8YTnvPmugFrtdMJWtR1XdVknR3/g2nmBJkT+vAruo="
        ];
      };

      environment.systemPackages = [
        pkgs.wl-clipboard
      ];

      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1"; # Electron/Chromium apps (Discord, VS Code...) on Wayland
      };
    }
  ];
}
