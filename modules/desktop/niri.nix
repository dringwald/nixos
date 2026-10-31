{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      programs.niri.enable = true;
      environment.systemPackages = [ pkgs.xwayland-satellite ];
      # Chromium and Electron apps (Brave, Bitwarden) run natively on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    };

  flake.modules.homeManager.desktop =
    { config, ... }:
    {
      # Links to the repo checkout, so edits to niri.kdl apply without a rebuild
      xdg.configFile."niri/config.kdl".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dev/nixos/modules/desktop/niri.kdl";
    };
}
