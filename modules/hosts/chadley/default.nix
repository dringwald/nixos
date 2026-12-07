{ config, inputs, ... }:
{
  flake.nixosConfigurations.chadley = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      base
      chadley
      server
    ];
  };

  flake.modules.nixos.chadley =
    { config, lib, pkgs, ... }:
    {
      imports = [
        inputs.disko.nixosModules.disko
        inputs.nixos-hardware.nixosModules.intel-nuc-8i7beh
        ./_disko.nix
        ./_hardware.nix
      ];

      environment.systemPackages = [
        pkgs.ghostty.terminfo
        # GPU usage monitor, built with AMD support only
        pkgs.nvtopPackages.amd
        # llama-bench, llama-cli and friends, the same build the service runs
        pkgs.llama-cpp-rocm
        # Hugging Face CLI (hf) for downloading models and managing the cache
        pkgs.python3Packages.huggingface-hub
        # Pangolin CLI, which also runs the site tunnel below
        pkgs.pangolin-cli
      ];

      networking.hostName = "chadley";

      networking.networkmanager.enable = true;
      users.users.david.extraGroups = [ "networkmanager" ];

      # Secure Boot keys are generated and enrolled on first boot
      boot.lanzaboote = {
        autoGenerateKeys.enable = true;
        autoEnrollKeys = {
          enable = true;
          autoReboot = true;
        };
      };

      zramSwap.enable = true;

      # Manages Thunderbolt devices; the eGPU itself is authorized by the udev rule below
      services.hardware.bolt.enable = true;

      # OpenAI-compatible LLM API on the RX 7900 XT, reached only through the Pangolin site tunnel.
      # Serves one model, downloaded from Hugging Face on first start.
      services.llama-cpp = {
        enable = true;
        package = pkgs.llama-cpp-rocm;
        settings = {
          # Loopback only; Newt proxies the Pangolin resource to it from this host
          host = "127.0.0.1";
          hf-repo = "unsloth/gemma-4-26B-A4B-it-GGUF:UD-Q4_K_M";
          ctx-size = 65536;
          parallel = 1;
          cache-type-k = "q8_0";
          cache-type-v = "q8_0";
          jinja = true;
          temp = 1.0;
          top-p = 0.95;
          top-k = 64;
          n-gpu-layers = 999;
          # Direct I/O loads the 16 GB model far faster than mmap with only 8 GB of RAM
          load-mode = "dio";
        };
      };

      # The eGPU shows up seconds into boot, after Thunderbolt authorization and amdgpu init.
      # Start llama.cpp only once its render node exists, or it falls back to the CPU.
      # The TBT5 dock can't be enrolled in bolt: authorizing returns EIO, yet the PCIe tunnel comes up.
      # So authorize every Thunderbolt device on arrival.
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="thunderbolt", ATTR{authorized}=="0", ATTR{authorized}="1"
        SUBSYSTEM=="drm", KERNEL=="renderD*", DRIVERS=="amdgpu", SYMLINK+="dri/egpu", TAG+="systemd", ENV{SYSTEMD_WANTS}+="llama-cpp.service"
      '';
      systemd.services.llama-cpp = {
        # Started only by the udev rule, so a missing eGPU doesn't stall boot or rebuilds
        wantedBy = lib.mkForce [ ];
        bindsTo = [ "dev-dri-egpu.device" ];
        after = [ "dev-dri-egpu.device" ];
        # Grants access to the GPU's /dev/dri and /dev/kfd nodes for ROCm
        serviceConfig.SupplementaryGroups = [ "render" ];
        # Keeps -hf downloads in the persisted state dir instead of the wiped /var/cache
        serviceConfig.Environment = lib.mkForce [ "LLAMA_CACHE=/var/lib/llama-cpp/hf" ];
      };

      # Pangolin site (Newt), the same unit `pangolin service install site` writes.
      # The secret holds SITE_ID, SITE_SECRET and PANGOLIN_ENDPOINT.
      age.secrets.pangolin_site.file = ../../../secrets/pangolin_site.age;
      systemd.services.pangolin-site = {
        description = "Pangolin site (Newt)";
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          EnvironmentFile = config.age.secrets.pangolin_site.path;
          ExecStart = "${lib.getExe pkgs.pangolin-cli} up site";
          Restart = "always";
          # Slow enough to stay under systemd's start limit, so an unreachable server is retried forever
          RestartSec = 10;
          UMask = "0077";
          PrivateTmp = true;
        };
      };

      environment.persistence."/persist".directories = [
        "/var/lib/boltd"
        {
          # llama.cpp runs as a DynamicUser, so its models live in /var/lib/private/llama-cpp
          directory = "/var/lib/private";
          mode = "0700";
        }
	"/etc/NetworkManager/system-connections"
        "/var/lib/NetworkManager"
      ];

      system.stateVersion = "27.05";
    };
}
