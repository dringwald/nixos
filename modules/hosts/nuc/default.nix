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
    { lib, pkgs, ... }:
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
      ];

      networking.hostName = "nuc";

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

      # OpenAI-compatible LLM API for Home Assistant and other LAN apps on the RX 7900 XT.
      # Serves one model, downloaded from Hugging Face on first start.
      services.llama-cpp = {
        enable = true;
        package = pkgs.llama-cpp-rocm;
        openFirewall = true;
        settings = {
          host = "0.0.0.0";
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
