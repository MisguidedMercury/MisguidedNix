{ config, flakePath, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git" # g* git aliases (gst, gco, glog...)
        "sudo" # Esc Esc puts sudo in front of the last command
        "extract" # `extract <archive>` for any format
        "colored-man-pages"
        "copypath" # copy the current path to the clipboard
        "dirhistory" # Alt+Left/Right through directory history
        "rust" # cargo/rustup completions
        "flutter" # flutter completions and fl* aliases
        "gh"
      ];
      # The prompt is Starship (below), so oh-my-zsh draws no theme.
      # To use an oh-my-zsh theme instead, set e.g. theme = "agnoster" and
      # programs.starship.enable = false.
      theme = "";
    };

    shellAliases = {
      # Files
      ls = "eza --icons --group-directories-first";
      ll = "eza -l --icons --git --group-directories-first";
      la = "eza -la --icons --git --group-directories-first";
      lt = "eza --tree --level=2 --icons";
      cat = "bat --paging=never";

      # NixOS (nh knows the flake is in ${flakePath})
      update = "nh os switch"; # rebuild and switch
      upgrade = "nh os switch --update"; # update flake inputs, then rebuild
      rebuild-boot = "nh os boot"; # apply on next boot
      rebuild-test = "nh os test"; # try without making it the boot default
      flake-update = "nix flake update --flake ${flakePath}";
      garbage = "nix-collect-garbage -d";
      cleanup = "nh clean all --keep 5";
      nsearch = "nh search";
      nixcfg = "cd ${flakePath}";
      nixedit = "zeditor ${flakePath}";

      # Git
      gs = "git status";
      ga = "git add .";
      gc = "git commit -m";
      gp = "git push";
      gl = "git pull";
      gd = "git diff";
      glog = "git log --oneline --graph --decorate";

      # Editor
      zed = "zeditor";
      e = "zeditor";

      # Rust
      cb = "cargo build";
      cr = "cargo run";
      ct = "cargo test";
      ccl = "cargo clippy --all-targets";
      cf = "cargo fmt";

      # Flutter
      fdoc = "flutter doctor -v";
      fpg = "flutter pub get";
      frun = "flutter run";
      fclean = "flutter clean && flutter pub get";

      # MisguidedMango desktop
      mango-check = "mango -p"; # check the Mango config for mistakes
      mango-reload = "~/.local/share/mango/scripts/mango-reload";
      bar-restart = "~/.local/share/mango/scripts/bar restart";
      bar-log = "~/.local/share/mango/scripts/bar log";
      mango-dev = "cd ${flakePath}/mango && zeditor .";

      # Misc
      projects = "cd ~/Projects";
      ff = "fastfetch";
      ports = "ss -tulpn";
      myip = "curl -s https://ifconfig.me && echo";
    };

    history = {
      size = 10000;
      save = 10000;
      path = "${config.xdg.dataHome}/zsh/history";
      ignoreDups = true;
      share = true;
    };
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      character = {
        success_symbol = "[➜](bold green)";
        error_symbol = "[➜](bold red)";
      };
    };
  };

  programs.eza = {
    enable = true;
    enableZshIntegration = false; # the ls/ll/la aliases above are used instead
  };
  programs.bat.enable = true;
  programs.fzf.enable = true;
  programs.zoxide.enable = true; # `z <dir>` jumps to frequent directories

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
  };

}
