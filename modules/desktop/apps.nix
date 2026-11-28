{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        brave
        bitwarden-desktop
        nautilus
        pangolin-cli
      ];
      # pangolin-cli's machine fingerprint, which identifies this device to the server
      environment.persistence."/persist".directories = [ "/etc/pangolin" ];
      services.gvfs.enable = true;
      programs.dconf.enable = true;
      fonts.packages = with pkgs; [
        noto-fonts
        noto-fonts-color-emoji
        nerd-fonts.sauce-code-pro
      ];

      # Brave: Bitwarden extension force-installed, built-in password manager off
      environment.etc."brave/policies/managed/policy.json".text = builtins.toJSON {
        PasswordManagerEnabled = false;
        ExtensionInstallForcelist = [
          "nngceckbapebfimnlniiiahkandclblb;https://clients2.google.com/service/update2/crx"
        ];
      };
    };

  flake.modules.homeManager.desktop = {
    programs.ghostty = {
      enable = true;
      settings.font-family = "SauceCodePro Nerd Font";
    };

    home.persistence."/persist".directories = [
      ".config/BraveSoftware"
      ".config/Bitwarden"
      ".config/dconf"
      ".config/pangolin"
    ];
  };
}
