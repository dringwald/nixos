{ config, inputs, ... }:
{
  flake.nixosConfigurations.nuc = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      base
      nuc
      server
    ];
  };

  flake.modules.nixos.nuc =
    { pkgs, ... }:
    {
      imports = [
        inputs.disko.nixosModules.disko
        # Same board as the NUC8i3BEK (Bean Canyon)
        inputs.nixos-hardware.nixosModules.intel-nuc-8i7beh
        ./_disko.nix
        ./_hardware.nix
      ];

      networking.hostName = "nuc";

      # Secure Boot keys are generated and enrolled on first boot
      boot.lanzaboote = {
        autoGenerateKeys.enable = true;
        autoEnrollKeys = {
          enable = true;
          autoReboot = true;
          # The NUC firmware has no built-in default keys; the Microsoft keys (default) cover the GPU option ROM
        };
      };

      zramSwap.enable = true;

      # Authorizes the Thunderbolt eGPU dock once enrolled with `boltctl enroll --policy auto`
      services.hardware.bolt.enable = true;

      # LLM API for Home Assistant and other LAN apps (Ollama and OpenAI-compatible) on the RX 7900 XT
      services.ollama = {
        enable = true;
        package = pkgs.ollama-rocm;
        host = "0.0.0.0";
        openFirewall = true;
      };

      # The eGPU shows up seconds into boot, after Thunderbolt authorization and amdgpu init.
      # Start Ollama only once its render node exists, or it falls back to the CPU.
      services.udev.extraRules = ''
        SUBSYSTEM=="drm", KERNEL=="renderD*", DRIVERS=="amdgpu", SYMLINK+="dri/egpu", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ollama.service"
      '';
      systemd.services.ollama = {
        bindsTo = [ "dev-dri-egpu.device" ];
        after = [ "dev-dri-egpu.device" ];
      };

      environment.persistence."/persist".directories = [
        "/var/lib/boltd"
        # Ollama runs as a DynamicUser, so its models live in /var/lib/private/ollama
        {
          directory = "/var/lib/private";
          mode = "0700";
        }
      ];

      system.stateVersion = "27.05";
    };
}
