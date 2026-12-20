{ pkgs, ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "MisguidedMercury";
        email = "hxnterwelch@icloud.com";
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      core.editor = "zeditor --wait";
      # Logins for non-GitHub remotes are saved in GNOME Keyring.
      # (github.com uses the gh helper below.)
      credential.helper = "${pkgs.git.override { withLibsecret = true; }}/bin/git-credential-libsecret";
    };
  };

  # Signs you in to GitHub (`gh auth login`) and serves those credentials to git.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings = {
      git_protocol = "https";
      editor = "zeditor --wait";
    };
  };

  programs.lazygit.enable = true;
}
