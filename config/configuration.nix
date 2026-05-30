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

  networking = {
    hostName = "saulRoad"; 
    useDHCP = true;
    interfaces.eno1.useDHCP = true;
    wireless.enable = false;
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
    };
  };
  
  # Define a user account.
  users.users.david = {
    isNormalUser = true;
    description = "David";
    extraGroups = [ "networkmanager" "wheel" "docker" "libvirtd" ];
    hashedPasswordFile = config.age.secrets.userpassword.path;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINn4e1BOv4fObAC8O8p6zUhXfAX5V99hrPgjkLIgVpxS Framework"
    ];
  };

  environment.systemPackages = with pkgs; [
    sbctl
    vim 
    wget
    curl
    nmap
    git
    agenix
  ];

  # Virtualization (Docker & Libvirtd)
  virtualisation.docker.enable = true;
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Flakes support
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # No touching!
  system.stateVersion = "25.11"; 

}

