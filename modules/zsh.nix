{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      users.users.david.shell = pkgs.zsh;
      programs.zsh = {
        enable = true;
        # Home-manager's zsh runs compinit after adding plugin completions
        enableGlobalCompInit = false;
        # History in a directory so it can be persisted (zsh saves by renaming over the file)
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
