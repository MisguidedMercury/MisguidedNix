# Build sharing: Midra compiles Denial (and everything else) once and serves
# its Nix store as a binary cache; Malenia downloads from it instead of
# compiling.
#
#   Midra    runs Harmonia on port 5000. Its signing key is generated on
#            first boot at /var/lib/harmonia-key/. Copy the public half into
#            this repo once:  cache-key-publish   (then commit and push).
#   Malenia  uses http://midra.local:5000 as an extra cache, trusted through
#            hosts/Midra/cache-key.pub. Until that file exists, nothing
#            changes. If Midra is off or asleep, Nix gives up on it after a
#            few seconds and uses cache.nixos.org / builds locally.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  isMidra = config.networking.hostName == "Midra";
  keyDir = "/var/lib/harmonia-key";
  publicKeyFile = ../Midra/cache-key.pub;
  havePublicKey = builtins.pathExists publicKeyFile;
in
lib.mkMerge [
  {
    # Find each other as <hostname>.local on the home network.
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
    };

    # Compressed swap in RAM, so big builds (Denial's Flutter engine) don't
    # run out of memory as easily.
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };
  }

  (lib.mkIf isMidra {
    systemd.services.harmonia-keygen = {
      description = "Create Midra's binary cache signing key";
      wantedBy = [ "multi-user.target" ];
      before = [ "harmonia.service" ];
      requiredBy = [ "harmonia.service" ];
      unitConfig.ConditionPathExists = "!${keyDir}/secret";
      serviceConfig.Type = "oneshot";
      script = ''
        mkdir -p ${keyDir}
        ${config.nix.package}/bin/nix-store --generate-binary-cache-key \
          midra-1 ${keyDir}/secret ${keyDir}/cache.pub
        chmod 600 ${keyDir}/secret
        chmod 644 ${keyDir}/cache.pub
      '';
    };

    services.harmonia.cache = {
      enable = true;
      signKeyPaths = [ "${keyDir}/secret" ];
    };
    networking.firewall.allowedTCPPorts = [ 5000 ];

    environment.systemPackages = [
      # First Denial build: half the cores and one job at a time, so the
      # Flutter engine compile doesn't exhaust RAM. Applies at next boot.
      (pkgs.writeShellApplication {
        name = "denial-build";
        text = ''
          cores=$(( $(nproc) / 2 ))
          [ "$cores" -ge 1 ] || cores=1
          echo "Building Midra with Denial on $cores cores (this takes hours)..."
          sudo nixos-rebuild boot --flake "''${1:-$HOME/Projects/MisguidedNix}#Midra" \
            --max-jobs 1 --cores "$cores" -L
          echo "Done. Reboot and pick Denial at the login screen."
        '';
      })
      # Copy the cache's public key into the repo so Malenia trusts it.
      (pkgs.writeShellApplication {
        name = "cache-key-publish";
        text = ''
          repo="''${1:-$HOME/Projects/MisguidedNix}"
          cp ${keyDir}/cache.pub "$repo/hosts/Midra/cache-key.pub"
          echo "Wrote $repo/hosts/Midra/cache-key.pub:"
          cat "$repo/hosts/Midra/cache-key.pub"
          echo
          echo "Commit and push it, then rebuild Malenia to use Midra's cache."
        '';
      })
    ];
  })

  (lib.mkIf (!isMidra && havePublicKey) {
    nix.settings = {
      extra-substituters = [ "http://midra.local:5000" ];
      extra-trusted-public-keys = [ (lib.fileContents publicKeyFile) ];
      connect-timeout = 5;
      fallback = true;
    };
  })
]
