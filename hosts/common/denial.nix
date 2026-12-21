# Denial (https://github.com/denialwm/denial), its login and its apps.
{
  config,
  lib,
  pkgs,
  ...
}:

{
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
