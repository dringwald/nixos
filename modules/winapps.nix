{ inputs, ... }:
{
  flake.modules.nixos.winapps =
    { pkgs, ... }:
    let
      # FreeRDP's verbose asserts abort xfreerdp when a RemoteApp window opens (re-entrant rail lock)
      winapps = inputs.winapps.packages.${pkgs.stdenv.hostPlatform.system}.winapps.override {
        freerdp = pkgs.freerdp.overrideAttrs (old: {
          cmakeFlags = old.cmakeFlags ++ [ "-DWITH_VERBOSE_WINPR_ASSERT=OFF" ];
        });
      };
      # Greeter session: the full Windows desktop over RDP, alone in Cage; signing out returns to the greeter
      windowsSession =
        (pkgs.writeTextDir "share/wayland-sessions/windows.desktop" ''
          [Desktop Entry]
          Name=Windows
          Comment=Full-screen Windows VM over RDP
          Exec=${pkgs.cage}/bin/cage -- ${pkgs.coreutils}/bin/env XDG_SESSION_TYPE=wayland ${winapps}/bin/winapps windows
          Type=Application
        '').overrideAttrs
          { passthru.providedSessions = [ "windows" ]; };
    in
    {
      services.displayManager.sessionPackages = [ windowsSession ];

      virtualisation.libvirtd = {
        enable = true;
        qemu.swtpm.enable = true;
      };
      programs.virt-manager.enable = true;
      users.users.david.extraGroups = [
        "libvirtd"
        "kvm"
      ];
      environment.sessionVariables.LIBVIRT_DEFAULT_URI = "qemu:///system";
      environment.systemPackages = [ winapps ];

      age.secrets.winapps_rdp_password = {
        file = ../secrets/winapps_rdp_password.age;
        owner = "david";
      };

      networking.firewall = {
        trustedInterfaces = [ "virbr0" ];
      };

      environment.persistence."/persist".directories = [ "/var/lib/libvirt" ];
      # New VM disk images skip btrfs copy-on-write
      systemd.tmpfiles.rules = [
        "d /var/lib/libvirt/images 0711 root root -"
        "h /var/lib/libvirt/images - - - - +C"
      ];
    };

  flake.modules.homeManager.winapps =
    { osConfig, ... }:
    {
      # RDP_ASKPASS hands the password to FreeRDP without putting it on the command line
      xdg.configFile."winapps/winapps.conf".text = ''
        RDP_USER="david"
        RDP_ASKPASS="bash -c 'cat ${osConfig.age.secrets.winapps_rdp_password.path}'"
        RDP_FLAGS="/cert:ignore /nego"
        WAFLAVOR="libvirt"
        APP_SCAN_TIMEOUT=120
        '';

      home.persistence."/persist".directories = [
        ".local/share/winapps"
        ".local/share/applications"
        ".local/bin"
      ];
    };
}
