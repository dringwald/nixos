{
  flake.modules.nixos.framework =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.pangolin-cli ];

      # Connects at boot with david's login; `up` needs root, and SUDO_* points it at david's ~/.config/pangolin
      systemd.services.pangolin = {
        description = "Pangolin client";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        path = [
          pkgs.iproute2
          pkgs.networkmanager
        ];
        # Wait for a connection, then until addresses and routes stay unchanged for 30s (Wi-Fi, dock, roaming)
        preStart = ''
          nm-online -q -t 120 || true
          for _ in $(seq 10); do
            [ -z "$(timeout 30 ip -o monitor address route)" ] && break
          done
        '';
        script = ''
          export SUDO_USER=david SUDO_UID=$(id -u david) SUDO_GID=$(id -g david)
          exec ${pkgs.pangolin-cli}/bin/pangolin up --attach
        '';
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = 5;
          TimeoutStartSec = "7min";
        };
      };

      # Machine fingerprint that identifies this device to the server
      environment.persistence."/persist".directories = [ "/etc/pangolin" ];
      home-manager.users.david.home.persistence."/persist".directories = [ ".config/pangolin" ];
    };
}
