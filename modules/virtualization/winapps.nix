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
      # x11 makes winapps pick xfreerdp, whose multimon is one window over all screens; Cage can't place SDL's window per screen
      mkSession =
        id: name: script:
        (pkgs.writeTextDir "share/wayland-sessions/${id}.desktop" ''
          [Desktop Entry]
          Name=${name}
          Comment=Full-screen Windows VM over RDP
          Exec=${pkgs.cage}/bin/cage -- ${pkgs.writeShellScript id script}
          Type=Application
        '').overrideAttrs
          { passthru.providedSessions = [ id ]; };
      # WINAPPS_DESKTOP_SCALE is read by winapps.conf below
      runWindows =
        scale: "exec env XDG_SESSION_TYPE=x11 WINAPPS_DESKTOP_SCALE=${scale} ${winapps}/bin/winapps windows";
    in
    {
      services.displayManager.sessionPackages = [
        (mkSession "windows-laptop" "Windows Laptop" (runWindows "125"))
        # Laptop panel off, the two 1080p screens at 100%, ordered by serial as in umbriel.toml
        # Cage places outputs in plug order and xfreerdp copies that layout, so pin positions here
        (mkSession "windows-work" "Windows Work" ''
          randr=${pkgs.wlr-randr}/bin/wlr-randr
          name() { $randr --json | ${pkgs.jq}/bin/jq -r --arg s "$1" '.[] | select(.serial == $s) | .name'; }
          $randr --output eDP-1 --off \
            --output "$(name F4LMQS013981)" --pos 0,0 \
            --output "$(name EALMQS053412)" --pos 1920,0
          ${runWindows "100"}
        '')
      ];

      virtualisation.libvirtd = {
        enable = true;
        qemu.swtpm.enable = true;
      };
      # Re-defines the VM from the repo XML on every boot and rebuild; virt-manager edits are overwritten
      systemd.services.libvirt-define-localwindows = {
        after = [ "libvirtd.service" ];
        requires = [ "libvirtd.service" ];
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [ ./LocalWindows.xml ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.libvirt}/bin/virsh -c qemu:///system define ${./LocalWindows.xml}";
        };
      };
      programs.virt-manager.enable = true;
      users.users.david.extraGroups = [
        "libvirtd"
        "kvm"
      ];
      environment.sessionVariables.LIBVIRT_DEFAULT_URI = "qemu:///system";
      environment.systemPackages = [ winapps ];

      age.secrets.winapps_rdp_password = {
        file = ../../secrets/winapps_rdp_password.age;
        owner = "david";
      };

      networking.firewall = {
        trustedInterfaces = [ "virbr0" ];
      };

      # SSH for the VM only: port 22 stays closed except on the trusted virbr0
      services.openssh = {
        enable = true;
        openFirewall = false;
        hostKeys = [
          {
            path = "/persist/etc/ssh/ssh_host_ed25519_key";
            type = "ed25519";
          }
        ];
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
        };
      };

      environment.persistence."/persist".directories = [ "/var/lib/libvirt" ];
    };

  flake.modules.homeManager.winapps =
    { osConfig, ... }:
    {
      # RDP_ASKPASS hands the password to FreeRDP without putting it on the command line
      xdg.configFile."winapps/winapps.conf".text = ''
        RDP_USER="david"
        RDP_ASKPASS="bash -c 'cat ${osConfig.age.secrets.winapps_rdp_password.path}'"
        RDP_FLAGS="/cert:ignore /nego /network:lan"
        RDP_IP="192.168.122.225"
        RDP_SCALE="125"
        # Greeter sessions set the full desktop's scale; apps keep RDP_SCALE
        RDP_DESKTOP_SCALE="''${WINAPPS_DESKTOP_SCALE:-inherit}"
        WAFLAVOR="libvirt"
        APP_SCAN_TIMEOUT=120
        RDP_FLAGS_WINDOWS="/multimon /f"
        VM_NAME="LocalWindows"
        '';

      home.persistence."/persist".directories = [
        ".local/share/winapps"
        ".local/share/applications"
        ".local/bin"
      ];
    };
}
