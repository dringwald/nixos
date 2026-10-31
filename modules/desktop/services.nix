{
  flake.modules.nixos.desktop = {
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
    security.rtkit.enable = true;
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services.upower.enable = true;
    users.users.david.extraGroups = [ "networkmanager" ];

    environment.persistence."/persist".directories = [
      {
        directory = "/etc/NetworkManager/system-connections";
        mode = "0700";
      }
      "/var/lib/NetworkManager"
      {
        directory = "/var/lib/bluetooth";
        mode = "0700";
      }
    ];
  };

  flake.modules.homeManager.desktop = {
    home.persistence."/persist".directories = [ ".local/state/wireplumber" ];
  };
}
