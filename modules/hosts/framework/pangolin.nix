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
        script = ''
          export SUDO_USER=david SUDO_UID=$(id -u david) SUDO_GID=$(id -g david)
          exec ${pkgs.pangolin-cli}/bin/pangolin up --attach --silent
        '';
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = 5;
        };
      };

      # Machine fingerprint that identifies this device to the server
      environment.persistence."/persist".directories = [ "/etc/pangolin" ];
      home-manager.users.david.home.persistence."/persist".directories = [ ".config/pangolin" ];
    };
}
