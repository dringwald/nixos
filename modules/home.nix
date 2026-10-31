{
  flake.modules.homeManager.base =
    { config, ... }:
    {
      programs.bash = {
        enable = true;
        historyFile = "${config.home.homeDirectory}/.local/state/bash/history";
      };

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
          directory = ".local/share/keyrings";
          mode = "0700";
        }
        ".local/state/bash"
      ];
    };
}
