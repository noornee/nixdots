{ pkgs, userSettings, ... }:
{
  environment.systemPackages = with pkgs; [
    home-manager
    neovim
  ];

  environment.variables = {
    EDITOR = "nvim";
  };

  nix.enable = false;
  programs.zsh.enable = true;
  services.openssh.enable = true;

  # Tailscale: use the official app (menu bar icon) instead of the nixpkgs daemon.
  # The app bundles its own CLI; the alias below keeps `tailscale status` etc. working.
  services.tailscale.enable = false;

  homebrew = {
    enable = true;
    casks = [ "tailscale-app" ];
  };

  environment.shellAliases.tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";

  # https://mynixos.com/nix-darwin/options/system
  system.defaults = {
    dock = {
      autohide = true;
      magnification = true;
      largesize = 40;
      tilesize = 35;
      mru-spaces = false;
      minimize-to-application = true;
      show-recents = false;
      show-process-indicators = true;
      orientation = "left"; # bottom, left, right
    };
  };

  system.primaryUser = userSettings.username;
  system.stateVersion = 6;
  nixpkgs.hostPlatform = "aarch64-darwin";
}
