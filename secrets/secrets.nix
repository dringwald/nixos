# secrets/secrets.nix
let
  framework = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINn4e1BOv4fObAC8O8p6zUhXfAX5V99hrPgjkLIgVpxS Framework";
  saulRoad = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHAa5c5XzIU37ZiT00rtt6t5hmySztQ6YC7zSFR9N9i+ root@saulRoad";
  
  systems = [ saulRoad ];
  users = [ framework ];
in
{
  "userpassword.age".publicKeys = users ++ systems;
  "cloudflare_api_key.age".publicKeys = users ++ systems;
  "ups_password.age".publicKeys = users ++ systems;
}
