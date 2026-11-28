{
  flake.modules.nixos.desktop = {
    # Noctalia Greeter configures greetd and lists the installed Wayland sessions
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ "david" ];
    };

    # The login password unlocks the keyring (Brave's cookie key, gh token)
    services.gnome.gnome-keyring.enable = true;
    security.pam.services.greetd.enableGnomeKeyring = true;

    # Remembers the last user and session
    environment.persistence."/persist".directories = [
      {
        directory = "/var/lib/noctalia-greeter";
        user = "greeter";
        group = "greeter";
        mode = "0750";
      }
    ];
  };
}
