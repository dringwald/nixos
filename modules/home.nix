{ config, inputs, ... }:
let
  hm = config.flake.modules.homeManager;
in
{
  flake.modules.nixos.base = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "hm-backup";
      users.david = {
        imports = [ hm.base ];
        home.stateVersion = "26.11";
        # HM master lags nixos-unstable's version bump; both track unstable, so the mismatch is expected
        home.enableNixpkgsReleaseCheck = false;
      };
    };
  };

  flake.modules.homeManager.base =
    { config, ... }:
    {
      programs.bash = {
        enable = true;
        historyFile = "${config.home.homeDirectory}/.local/state/bash/history";
      };

      # All state of Claude Code (installed by base), including .claude.json, lives in this persisted folder
      home.sessionVariables.CLAUDE_CONFIG_DIR = "${config.home.homeDirectory}/.claude";

      home.persistence."/persist".directories = [
        "Documents"
        "Music"
        "Pictures"
        "Videos"
        "dev"
        {
          directory = ".ssh";
          mode = "0700";
        }
        {
          directory = ".claude";
          mode = "0700";
        }
        {
          directory = ".local/share/keyrings";
          mode = "0700";
        }
        ".local/state/bash"
      ];
    };
}
