{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    {
      # nixpkgs names the plan "Iosevka${set}"; the family inside stays "Iosevka"
      fonts.packages = [
        (pkgs.iosevka.override {
          privateBuildPlan = (lib.importTOML ./iosevka.toml).buildPlans.Iosevka;
          set = "Custom";
        })
      ];
    };
}
