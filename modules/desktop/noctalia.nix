{
  flake.modules.homeManager.desktop = {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      # Changes made in Noctalia's settings UI go to ~/.local/state/noctalia/settings.toml and override these
      settings = {
        shell.polkit_agent = true;
        idle.behavior = {
          lock = {
            timeout = 600;
            action = "lock";
            enabled = true;
          };
          screen-off = {
            timeout = 660;
            action = "screen_off";
            enabled = true;
          };
        };
      };
    };

    home.persistence."/persist".directories = [
      ".local/state/noctalia"
      ".local/share/noctalia"
    ];
  };
}
