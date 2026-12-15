{ lib, ... }:

{
  networking.hostName = "helium";

  system.primaryUser = "readabi1ity";

  users.users.readabi1ity = {
    name = "readabi1ity";
    home = "/Users/readabi1ity";
  };

  homebrew.casks = [
    "elgato-stream-deck"
    "discord"
    "vivaldi"
    "vlc"
    "adobe-creative-cloud"
    "android-platform-tools"
    "orbstack"
    "mullvad-vpn"
  ];

  home-manager.users.readabi1ity = {
    imports = [ ../modules/home ];
    dotfiles.localGitHubKey = true;
  };
}
