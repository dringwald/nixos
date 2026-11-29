{
  flake.modules.nixos.dev =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        zed-editor
	commitizen
	prek
        # Claude Code's sandbox
        bubblewrap
        socat
        nodejs
      ];

      # Daemon starts on first use of the docker socket, not at boot
      virtualisation.docker = {
        enable = true;
        enableOnBoot = false;
      };
      users.users.david.extraGroups = [ "docker" ];
      environment.persistence."/persist".directories = [ "/var/lib/docker" ];
    };

  flake.modules.homeManager.dev =
    { config, ... }:
    {
      programs.git = {
        enable = true;
        settings.user = {
          name = "David Ringwald";
          email = "32908371+dringwald@users.noreply.github.com";
        };
      };
      programs.gh.enable = true;

      # All Claude Code state, including .claude.json, lives in this persisted folder
      home.sessionVariables.CLAUDE_CONFIG_DIR = "${config.home.homeDirectory}/.claude";
      programs.claude-code = {
        enable = true;
        package = null; # installed by base
        mutableSettings = true;
        settings = {
          sandbox = {
            enabled = true;
            failIfUnavailable = true;
            filesystem.denyRead = [ "~/.ssh" ];
          };
          permissions.deny = [ "Read(~/.ssh/**)" ];
        };
      };

      home.persistence."/persist".directories = [
        {
          directory = ".claude";
          mode = "0700";
        }
        ".config/gh"
        ".config/zed"
        ".local/share/zed"
        ".local/share/uv"
      ];
    };
}
