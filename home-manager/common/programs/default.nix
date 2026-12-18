{
  config,
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    ./lf
    ./zellij
    ./font.nix
    ./git.nix
    ./fastfetch.nix
    ./tmux.nix
  ];

  home.sessionVariables.SOPS_AGE_KEY_FILE = "${config.xdg.configHome}/sops/age/keys.txt";

  home.packages =
    with pkgs;
    [
      # neovim nightly (0.13-dev); stable `neovim` stays in hosts/*/configuration.nix as a fallback
      inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default

      #utils
      rsync
      inetutils
      jq
      eza
      tree
      bat
      tmux
      yt-dlp
      mergiraf
      gh
      htop
      btop
      ripgrep
      ffmpeg
      p7zip
      fzf
      grpcurl
      clipse
      claude-code
      tree-sitter
      lsof
      gnupg
      sops
      age # gives age-keygen
      apacheHttpd
      android-tools

      # lua
      lua5_1
      lua5_1.pkgs.luarocks
      lua-language-server
      stylua

      #go
      go
      gopls
      gofumpt
      golangci-lint
      govulncheck
      gosec
      gitleaks
      gotools # includes goimports
      gomodifytags

      #nix
      nixfmt # official nix formatter
      # nix-init
      nixd
      nil
      nh

      #python
      python3
      basedpyright
      # python3.pkgs.pip

      nodejs
      pnpm
      yarn

      rustup

      typescript

      #other
      bruno
      # postman
      slack
      gnumake
      just
      zrok
      # terraform
      witr
      aria2

      #ollama
      k6

      # unfree
      mongodb-compass
      ngrok
    ]
    # on macOS the CLI comes from the Tailscale app (see hosts/macbook/configuration.nix)
    ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ tailscale ];
}
