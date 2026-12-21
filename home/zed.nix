# Zed: default editor, set up for Rust, Flutter/Dart and Nix, and for working
# on the MisguidedMango desktop shell (Quickshell QML + shell scripts).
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
      "basher" # bash: the desktop's scripts (mango/share/scripts)
      "qml" # Quickshell's QML, served by qmlls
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
      qt6.qtdeclarative # qmlls / qmlformat for QML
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

      # Loads each project's .envrc (nix-direnv), so a dev shell's tools and
      # libraries (mango/.envrc: Quickshell, QML_IMPORT_PATH) reach the
      # language servers and the terminal.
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
          tab_size = 4;
        };
        QML = {
          tab_size = 4;
          language_servers = [ "qmlls" ];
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
        # -E: take import paths from QML_IMPORT_PATH (set by mango/.envrc);
        # Quickshell also writes .qmlls.ini beside its shell.qml.
        qmlls.binary = {
          path = "${pkgs.qt6.qtdeclarative}/bin/qmlls";
          arguments = [ "-E" ];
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
