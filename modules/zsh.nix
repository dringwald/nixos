{
  flake.modules.nixos.base =
    { config, pkgs, ... }:
    {
      users.users.david.shell = pkgs.zsh;
      programs.zsh = {
        enable = true;
        # On home-manager hosts, its zsh runs compinit after adding plugin completions
        enableGlobalCompInit = !(config ? home-manager);
        # History in a directory so framework can persist it (zsh saves by renaming over the file)
        histFile = "$HOME/.local/state/zsh/history";
        interactiveShellInit = ''[[ -d ''${HISTFILE:h} ]] || mkdir -p ''${HISTFILE:h}'';
      };
      programs.starship.enable = true;
      programs.zoxide.enable = true;
    };

  flake.modules.homeManager.base =
    { lib, osConfig, pkgs, ... }:
    {
      programs.fzf.enable = true;
      programs.zsh = {
        enable = true;
        # fzf-tab loads after compinit (570) and before autosuggestions (700) wrap the widgets
        initContent = lib.mkOrder 600 "source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh";
        history.path = osConfig.programs.zsh.histFile;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;
        plugins = [
          {
            name = "zsh-completions";
            src = "${pkgs.zsh-completions}/share/zsh/site-functions";
          }
          {
            name = "you-should-use";
            src = "${pkgs.zsh-you-should-use}/share/zsh/plugins/you-should-use";
          }
          {
            name = "nix-shell";
            src = "${pkgs.zsh-nix-shell}/share/zsh/plugins/zsh-nix-shell";
          }
        ];
      };

      home.persistence."/persist".directories = [
        ".local/state/zsh"
        ".local/share/zoxide"
      ];
    };
}
