# `denial-setup`: clones the Denial sources into ~/Projects/Denial and wires
# each checkout to the dev shell in this flake, so Zed (through direnv) has
# the right toolchain and libraries for the Rust compositor and Dart shell.
{ pkgs, flakePath, ... }:

let
  denial-setup = pkgs.writeShellApplication {
    name = "denial-setup";
    runtimeInputs = with pkgs; [
      git
      gh
      direnv
      coreutils
    ];
    text = ''
      usage() {
        cat <<'USAGE'
      Usage: denial-setup [--fork]

      Clones Denial, its plugins, apps and Droidloom into ~/Projects/Denial,
      adds a git-ignored .envrc that loads `nix develop ${flakePath}#denial`,
      and a git-ignored .zed/settings.json for the Rust workspace.

        --fork   also fork each repository to your GitHub account (gh) and add
                 it as the `fork` remote. Denial takes no pull requests: push
                 work to your fork and link the branch in a GitHub issue.
      USAGE
      }

      fork=0
      case "''${1:-}" in
        --fork) fork=1 ;;
        -h|--help) usage; exit 0 ;;
        "") ;;
        *) usage; exit 1 ;;
      esac

      root="$HOME/Projects/Denial"
      mkdir -p "$root"

      exclude() { # add a path to the checkout's local, untracked ignore list
        local repo="$1" path="$2"
        grep -qxF "$path" "$repo/.git/info/exclude" 2>/dev/null || echo "$path" >> "$repo/.git/info/exclude"
      }

      for name in denial denial-plugins denial-apps droidloom; do
        dir="$root/$name"
        if [ ! -d "$dir/.git" ]; then
          echo "==> Cloning denialwm/$name"
          git clone "https://github.com/denialwm/$name.git" "$dir"
        else
          echo "==> $name already cloned, skipping"
        fi

        if [ ! -e "$dir/.envrc" ]; then
          echo "use flake ${flakePath}#denial" > "$dir/.envrc"
        fi
        exclude "$dir" ".envrc"
        exclude "$dir" ".direnv/"
        (cd "$dir" && direnv allow)

        if [ "$fork" = 1 ]; then
          (cd "$dir" && gh repo fork "denialwm/$name" --remote --remote-name fork --clone=false) || true
        fi
      done

      # rust-analyzer: Denial's Cargo workspace is compositor/, built with the
      # `flutter` feature.
      if [ ! -e "$root/denial/.zed/settings.json" ]; then
        mkdir -p "$root/denial/.zed"
        cat > "$root/denial/.zed/settings.json" <<'JSON'
      {
        "lsp": {
          "rust-analyzer": {
            "initialization_options": {
              "linkedProjects": ["compositor/Cargo.toml"],
              "cargo": { "features": ["flutter"] },
              "check": { "command": "clippy" }
            }
          }
        }
      }
      JSON
      fi
      exclude "$root/denial" ".zed/"

      cat <<EOF2

      Done. Open it with:  zeditor $root/denial
      Build:   cd $root/denial && tools/denial-pc doctor && tools/denial-pc build
      Plugins: denial-plugins (see docs/PLUGIN_DEVELOPMENT.md)
      EOF2
    '';
  };
in
{
  home.packages = [ denial-setup ];
}
