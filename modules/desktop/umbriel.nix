{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      programs.umbriel.enable = true;
      # Umbriel starts Xwayland itself but needs it on PATH
      environment.systemPackages = [ pkgs.xwayland ];
      # Chromium and Electron apps (Brave, Bitwarden) run natively on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    };

  flake.modules.homeManager.desktop =
    { config, ... }:
    {
      # Links to the repo checkout, so edits to umbriel.toml apply without a rebuild
      xdg.configFile."umbriel/config.toml".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dev/nixos/modules/desktop/umbriel.toml";
    };
}
