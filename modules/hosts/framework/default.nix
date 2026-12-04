{ config, inputs, ... }:
let
  hm = config.flake.modules.homeManager;
in
{
  flake.nixosConfigurations.framework = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      base
      framework
      desktop
      dev
      gaming
      winapps
    ];
  };

  flake.modules.nixos.framework = { pkgs, ... }: {
    imports = [
      inputs.disko.nixosModules.disko
      inputs.nixos-hardware.nixosModules.framework-16-7040-amd
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
    ];

    networking.hostName = "framework";

    # Secure Boot keys are generated and enrolled on first boot
    boot.lanzaboote = {
      autoGenerateKeys.enable = true;
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
        includeFirmwareBuiltinKeys = true;
      };
    };

    # Graphical boot splash (default bgrt theme); also draws the LUKS prompt, hides kernel text
    boot.plymouth.enable = true;
    boot.consoleLogLevel = 3;
    boot.kernelParams = [
      "quiet"
      "udev.log_level=3"
    ];
    boot.loader.timeout = 0;

    # Disk swapfile in @swap (see _disko.nix) is for hibernation; zram handles everyday swapping
    zramSwap.enable = true;
    services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
    systemd.sleep.settings.Sleep.HibernateDelaySec = "2h";
    services.upower.criticalPowerAction = "Hibernate";

    # Performance profile on mains, balanced on battery; set at boot and on every plug/unplug
    systemd.services.power-profile-ac = {
      after = [ "power-profiles-daemon.service" ];
      requires = [ "power-profiles-daemon.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig.Type = "oneshot";
      path = [ pkgs.power-profiles-daemon ];
      script = ''
        if [ "$(cat /sys/class/power_supply/ACAD/online)" = 1 ]; then
          powerprofilesctl set performance
        else
          powerprofilesctl set balanced
        fi
      '';
    };
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", KERNEL=="ACAD", RUN+="${pkgs.systemd}/bin/systemctl start --no-block power-profile-ac.service"
    '';

    # Fingerprint unlocks sudo; Noctalia's lock screen talks to fprintd itself
    services.fprintd.enablePam = false;
    security.pam.services.sudo.fprintAuth = true;

    # Authorizes Thunderbolt/USB4 devices (the eGPU dock) once enrolled with `boltctl enroll`
    services.hardware.bolt.enable = true;

    environment.persistence."/persist".directories = [
      "/var/lib/boltd"
      {
        directory = "/var/lib/fprint";
        mode = "0700";
      }
      "/var/lib/fwupd"
      "/var/lib/power-profiles-daemon"
    ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "hm-backup";
      users.david = {
        imports = with hm; [
          base
          desktop
          dev
          gaming
          winapps
        ];
        home.stateVersion = "26.11";
        # HM master lags nixos-unstable's version bump; both track unstable, so the mismatch is expected
        home.enableNixpkgsReleaseCheck = false;
      };
    };

    system.stateVersion = "26.11";
  };
}
