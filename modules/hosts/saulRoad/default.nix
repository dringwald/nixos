{ config, inputs, ... }:
{
  flake.nixosConfigurations.saulRoad = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = with config.flake.modules.nixos; [
      base
      saulRoad
    ];
  };

  flake.modules.nixos.saulRoad =
    { config, ... }:
    {
      imports = [ ./_hardware.nix ];

      networking = {
        hostName = "saulRoad";
        wireless.enable = false;

        # For Incus and Home Assistant -- dhcp needs to be on the bridge, and not on the interface
        useDHCP = false;
        bridges.br0.interfaces = [ "eno1" ];
        interfaces.eno1.useDHCP = false;
        interfaces.br0.useDHCP = true;

        firewall.allowedTCPPorts = [ 3493 ]; # NUT
      };

      boot.kernel.sysctl = {
        # Enable global IPv6 forwarding so the host routes packets to the VM
        "net.ipv6.conf.all.forwarding" = 1;
        "net.ipv6.conf.default.forwarding" = 1;

        # Ensure the bridge explicitly accepts router advertisements
        "net.ipv6.conf.br0.accept_ra" = 2;

        "net.bridge.bridge-nf-call-iptables" = 0;
        "net.bridge.bridge-nf-call-ip6tables" = 0;
      };

      # Intel AMT Serial over lan support
      boot.kernelParams = [ "console=ttyS0,115200n8" ];

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "prohibit-password";
        };
      };

      users.users.david = {
        extraGroups = [
          "docker"
          "incus-admin"
        ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINn4e1BOv4fObAC8O8p6zUhXfAX5V99hrPgjkLIgVpxS Framework"
        ];
      };

      environment.persistence."/persist" = {
        directories = [
          "/var/lib/incus"
          "/var/lib/docker"
        ];
        files = [
          "/etc/ssh/ssh_host_ed25519_key"
          "/etc/ssh/ssh_host_ed25519_key.pub"
          "/etc/ssh/ssh_host_rsa_key"
          "/etc/ssh/ssh_host_rsa_key.pub"
        ];
      };

      age.secrets.cloudflare_api_key.file = ../../../secrets/cloudflare_api_key.age;
      services.cloudflare-ddns = {
        enable = true;
        credentialsFile = config.age.secrets.cloudflare_api_key.path;
        domains = [ "home.dkrio.org" ];
      };

      virtualisation = {
        docker.enable = true;
        incus = {
          enable = true;
          ui.enable = true;
        };
      };

      environment.shellAliases = {
        _up = "docker compose up -d";
        _down = "docker compose down";
        claudebox = "incus exec claudebox -- su - david";
      };

      age.secrets.ups_password.file = ../../../secrets/ups_password.age;
      power.ups = {
        enable = true;
        mode = "netserver";
        ups.myups = {
          driver = "usbhid-ups";
          port = "auto";
          description = "CyberPower 1400VA";
        };
        upsd.listen = [
          {
            address = "0.0.0.0";
            port = 3493;
          }
        ];
        users.nut-admin = {
          passwordFile = config.age.secrets.ups_password.path;
          upsmon = "primary";
        };
        upsmon = {
          enable = true;
          monitor.myups = {
            powerValue = 1;
            system = "myups@localhost";
            user = "nut-admin";
            type = "primary";
          };
        };
      };

      system.stateVersion = "25.11";
    };
}
