{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;
        extraCompatPackages = [ pkgs.proton-ge-bin ];
      };
      programs.gamemode.enable = true;
      programs.gamescope.enable = true;
      environment.systemPackages = [ pkgs.mangohud ];
      users.users.david.extraGroups = [ "gamemode" ];
    };

  flake.modules.homeManager.gaming = {
    home.persistence."/persist".directories = [
      ".local/share/Steam"
      ".steam"
    ];
  };
}
