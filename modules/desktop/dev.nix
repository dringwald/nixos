{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.zed-editor ];
    };

  flake.modules.homeManager.desktop = {
    home.persistence."/persist".directories = [
      ".config/zed"
      ".local/share/zed"
    ];
  };
}
