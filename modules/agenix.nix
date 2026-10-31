{ inputs, ... }:
{
  flake.modules.nixos.base =
    { config, pkgs, ... }:
    {
      imports = [ inputs.agenix.nixosModules.default ];
      environment.systemPackages = [ inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default ];

      age.identityPaths = [ "/persist/etc/ssh/ssh_host_ed25519_key" ];
      age.secrets.userpassword.file = ../secrets/userpassword.age;
      users.users.david.hashedPasswordFile = config.age.secrets.userpassword.path;
    };
}
