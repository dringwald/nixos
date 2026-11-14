{ inputs, ... }:
{
  flake.modules.nixos.base =
    { lib, pkgs, ... }:
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      boot.loader.systemd-boot.enable = lib.mkForce false;
      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        configurationLimit = 10;
        settings.reboot-for-bitlocker = true;
      };

      environment.persistence."/persist".directories = [ "/var/lib/sbctl" ];
      environment.systemPackages = [ pkgs.sbctl ];
    };
}
