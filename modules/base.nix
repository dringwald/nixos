{ inputs, ... }:
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      boot.kernelPackages = pkgs.linuxPackages_latest;
      networking.nftables.enable = true;
      time.timeZone = "America/New_York";
      i18n.defaultLocale = "en_US.UTF-8";

      users.mutableUsers = false;
      users.users.root.hashedPassword = "!";
      users.users.david = {
        isNormalUser = true;
        description = "David";
        extraGroups = [ "wheel" ];
      };
      security.sudo.extraConfig = ''
        Defaults lecture = never
      '';

      nixpkgs.config.allowUnfree = true;
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
      services.btrfs.autoScrub.enable = true;

      programs.vim = {
        enable = true;
        defaultEditor = true;
      };
      environment.shellAliases._rebuild = "sudo nixos-rebuild switch --flake";
      environment.systemPackages = with pkgs; [
        wget
        curl
        nmap
        git
        uv
        usbutils # lsusb
        inputs.claude-code.packages.${stdenv.hostPlatform.system}.default
      ];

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
    };
}
