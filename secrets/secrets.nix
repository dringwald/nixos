# Which keys can decrypt each secret. Re-encrypt after changes: `agenix -r` (run in this directory).
let
  # User key; recipient of every secret
  david = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINn4e1BOv4fObAC8O8p6zUhXfAX5V99hrPgjkLIgVpxS Framework";

  # Host keys (/persist/etc/ssh/ssh_host_ed25519_key.pub)
  saulRoad = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHAa5c5XzIU37ZiT00rtt6t5hmySztQ6YC7zSFR9N9i+ root@saulRoad";
  framework = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINJ+Jv6xMpHrAOSFuELfiRTAJ15ob5NwT631PoSTI12V root@framework";
  chadley = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDCMYaIJ6rkU3XCzlCkrNgnQDHg1cvbvkdBl7344nt3+ root@nuc";
in
{
  "userpassword.age".publicKeys = [
    david
    saulRoad
    framework
    chadley
  ];
  "cloudflare_api_key.age".publicKeys = [
    david
    saulRoad
  ];
  "ups_password.age".publicKeys = [
    david
    saulRoad
  ];
  "winapps_rdp_password.age".publicKeys = [
    david
    framework
  ];
  "pangolin_site.age".publicKeys = [
    david
    chadley
  ];
}
