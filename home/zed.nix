# Zed: default editor, set up for Rust, Flutter/Dart and Nix, and for working
# on Denial (Rust compositor + Dart/Flutter shell and plugins).
{
  pkgs,
  lib,
  flakePath,
  ...
}:

{
  programs.zed-editor = {
    enable = true;
    defaultEditor = true; # EDITOR / VISUAL = "zeditor -w"

    extensions = [
      "nix"
      "dart" # Dart/Flutter language server (uses the `dart` from Flutter)
      "toml"
      "basher" # bash: Denial's tools/ are shell scripts
      "git-firefly"
      "make"
    ];

    # Language servers and formatters on Zed's PATH, so it never downloads
    # its own (those don't run on NixOS without nix-ld).
    extraPackages = with pkgs; [
      rust-analyzer
      nixd
      nil
      nixfmt
      taplo
      bash-language-server
      shellcheck
      shfmt
      package-version-server
      yaml-language-server
      vscode-langservers-extracted # JSON
      lldb # Rust debugging (CodeLLDB)
    ];

    # Zed can still change settings from its UI; these are the starting point.
    mutableUserSettings = true;

    userSettings = {
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      auto_update = false; # updates come from nixpkgs

      ui_font_family = "Noto Sans";
      buffer_font_family = "JetBrainsMono Nerd Font";
      buffer_font_size = 15;
      ui_font_size = 16;
      theme = {
        mode = "system";
        light = "One Light";
        dark = "One Dark";
      };

      terminal = {
        shell = "system";
        font_family = "JetBrainsMono Nerd Font";
      };

      # Loads each project's .envrc (nix-direnv), so the Denial dev shell's
      # libraries are visible to rust-analyzer and the terminal.
      load_direnv = "shell_hook";

      format_on_save = "on";
      tab_size = 2;
      inlay_hints.enabled = true;
      git.inline_blame.enabled = true;

      languages = {
        Nix = {
          language_servers = [
            "nixd"
            "nil"
          ];
          formatter.external = {
            command = "nixfmt";
            arguments = [ ];
          };
        };
        Rust = {
          tab_size = 4;
          language_servers = [ "rust-analyzer" ];
        };
        Dart = {
          tab_size = 2;
          language_servers = [ "dart" ];
        };
        "Shell Script" = {
          tab_size = 2;
        };
      };

      lsp = {
        rust-analyzer = {
          binary.path = lib.getExe pkgs.rust-analyzer;
          initialization_options = {
            check.command = "clippy";
            cargo.allFeatures = false;
            procMacro.enable = true;
          };
        };
        nixd = {
          binary.path = lib.getExe pkgs.nixd;
          settings = {
            nixpkgs.expr = "import (builtins.getFlake \"${flakePath}\").inputs.nixpkgs { }";
            formatting.command = [ "nixfmt" ];
            options = {
              nixos.expr = "(builtins.getFlake \"${flakePath}\").nixosConfigurations.Midra.options";
              home-manager.expr = "(builtins.getFlake \"${flakePath}\").nixosConfigurations.Midra.options.home-manager.users.type.getSubOptions []";
            };
          };
        };
        dart.settings = {
          lineLength = 80;
          completeFunctionCalls = true;
          showTodos = true;
        };
      };
    };

    userKeymaps = [ ];
  };
}
