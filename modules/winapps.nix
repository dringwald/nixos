{ inputs, ... }:
{
  flake.modules.nixos.winapps =
    { pkgs, ... }:
    {
      virtualisation.libvirtd = {
        enable = true;
        qemu.swtpm.enable = true;
      };
      programs.virt-manager.enable = true;
      users.users.david.extraGroups = [
        "libvirtd"
        "kvm"
      ];
      environment.sessionVariables.LIBVIRT_DEFAULT_URI = "qemu:///system";
      environment.systemPackages = [ inputs.winapps.packages.${pkgs.stdenv.hostPlatform.system}.winapps ];

      age.secrets.winapps_rdp_password = {
        file = ../secrets/winapps_rdp_password.age;
        owner = "david";
      };

      environment.persistence."/persist".directories = [ "/var/lib/libvirt" ];
      # New VM disk images skip btrfs copy-on-write
      systemd.tmpfiles.rules = [
        "d /var/lib/libvirt/images 0711 root root -"
        "h /var/lib/libvirt/images - - - - +C"
      ];
    };

  flake.modules.homeManager.winapps =
    { osConfig, ... }:
    {
      # RDP_ASKPASS hands the password to FreeRDP without putting it on the command line
      xdg.configFile."winapps/winapps.conf".text = ''
        RDP_USER="david"
        RDP_ASKPASS="cat ${osConfig.age.secrets.winapps_rdp_password.path}"
        WAFLAVOR="libvirt"
      '';

      home.persistence."/persist".directories = [
        ".local/share/winapps"
        ".local/share/applications"
        ".local/bin"
      ];
    };
}
