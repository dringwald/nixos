# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{

  # Lanzaboote secure boot
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };	
  #boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ipv6
  boot.kernel.sysctl = {
    # Enable global IPv6 forwarding so the host routes packets to the VM
    "net.ipv6.conf.all.forwarding" = 1;
    "net.ipv6.conf.default.forwarding" = 1;

    # Ensure the bridge explicitly accepts router advertisements
    "net.ipv6.conf.br0.accept_ra" = 2; 
  
    # Existing bridge optimizations
    "net.bridge.bridge-nf-call-iptables" = 0;
    "net.bridge.bridge-nf-call-ip6tables" = 0;
  };

  networking = {
    hostName = "saulRoad"; 
    wireless.enable = false;

    # For Incus and Home Assistant -- dhcp needs to be on the bridge, and not on the interface
    useDHCP = false;
    bridges.br0.interfaces = [ "eno1" ];
    interfaces.eno1.useDHCP = false;
    interfaces.br0.useDHCP = true;

    nftables.enable = true;
    firewall.allowedTCPPorts = [3493];
  };

  # Configure network connections interactively with nmcli or nmtui.
  # networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  # Impermanence setup doesn't need mutable users
  users.mutableUsers = false;

  # Disable root password
  users.users.root = {
    hashedPassword = "!";
  };

  age = {
    identityPaths = ["/persist/etc/ssh/ssh_host_ed25519_key"];
    secrets = {
      userpassword.file = ../secrets/userpassword.age; 
      cloudflare_api_key.file = ../secrets/cloudflare_api_key.age;
    };
  };
  
  # Define a user account.
  users.users.david = {
    isNormalUser = true;
    description = "David";
    extraGroups = [ "wheel" "docker" "incus-admin" ];
    hashedPasswordFile = config.age.secrets.userpassword.path;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINn4e1BOv4fObAC8O8p6zUhXfAX5V99hrPgjkLIgVpxS Framework"
    ];
  };

  services.cloudflare-ddns = {
    enable = true;
    credentialsFile = config.age.secrets.cloudflare_api_key.path;
    domains = ["home.dkrio.org"]; 
 };

  environment.shellAliases = {
    _rebuild = "sudo nixos-rebuild switch --flake";
    _up = "docker compose up -d";
    _down = "docker compose down";
    claudebox = "incus exec claudebox -- su - david";
  };

  environment.systemPackages = with pkgs; [
    sbctl
    vim 
    wget
    curl
    nmap
    git
    uv
    claude-code
    usbutils #lsusb
  ];

  # Virtualization (Docker & Libvirtd)
  virtualisation = {
    docker.enable = true;
    incus = {
      enable = true;
      ui.enable = true;
    };
  };


  power.ups = {
    enable = true;
    mode = "netserver";
    ups.myups = {
      driver = "usbhid-ups";
      port = "auto";
      description = "CyberPower 1400VA";
    };
    upsd.listen = [
      { address = "0.0.0.0"; port = 3493; } 
    ];
    users.nut-admin = {
      passwordFile = "/persist/ups-password.txt";
      upsmon = "primary";
    };
    upsmon = {
      enable = true;
      monitor.myups = {
        powerValue = 1;
        system = "myups@localhost";
        user = "nut-admin";
        passwordFile = "/persist/ups-password.txt";
        type = "primary";
      };  
    };
  };

    #users."nut-admin" = {
    #  passwordFile = "/persist/ups-password.txt";
    #  upsmon = "primary";
    #};

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Flakes support
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Intel AMT Serial over lan support
  boot.kernelParams = [ "console=ttyS0,115200n8" ];


  # uv support
  environment.localBinInPath = true;
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      libffi
      glibc
    ];
  };


  # No touching!
  system.stateVersion = "25.11"; 

}

