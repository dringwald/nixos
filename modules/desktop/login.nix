{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      services.greetd = {
        enable = true;
        settings.default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
      };

      # The login password unlocks the keyring (Brave's cookie key, gh token)
      services.gnome.gnome-keyring.enable = true;
      security.pam.services.greetd.enableGnomeKeyring = true;

      environment.persistence."/persist".directories = [
        {
          directory = "/var/cache/tuigreet";
          user = "greeter";
          group = "greeter";
        }
      ];
    };
}
