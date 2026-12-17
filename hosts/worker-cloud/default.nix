{ self, inputs, options, pkgs, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "worker-cloud";
  # Headless server: networkd with a fixed address instead of NetworkManager.
  networking.useDHCP = false;
  networking.useNetworkd = true;
  systemd.network.networks."10-lan" = {
    matchConfig.Name = "en*";
    address = [ "10.0.1.20/24" ];
    gateway = [ "10.0.1.1" ];
    dns = [ "10.0.1.1" ];
  };

  # Netbird pushes its DNS settings through resolved.
  services.resolved.enable = true;

  networking.firewall.allowedTCPPorts = [ 22 ];

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  console.keyMap = "de";

  services.qemuGuest.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      # The NixOS default offers only the -etm MACs; the Rex iOS app speaks
      # neither, so the plain HMAC-SHA2 ones that OpenSSH itself still enables
      # are added after them.
      Macs = [
        "hmac-sha2-512-etm@openssh.com"
        "hmac-sha2-256-etm@openssh.com"
        "umac-128-etm@openssh.com"
        "hmac-sha2-512"
        "hmac-sha2-256"
      ];
    };
  };

  # Join the network once with
  # `sudo netbird up --management-url <url> --setup-key <key>`;
  # without the url the client enrolls with NetBird Cloud.
  # The state lives in /var/lib/netbird and survives rebuilds.
  services.netbird.enable = true;

  programs.mosh = {
    enable = true;
    openFirewall = false;
  };
  networking.firewall.interfaces."wt0".allowedUDPPortRanges = [
    { from = 60000; to = 61000; }
  ];

  programs.zsh.enable = true;
  programs.starship.enable = true;
  programs.zoxide.enable = true;
  programs.direnv = {
    enable = true;
    enableZshIntegration = false;
  };

  # One ssh-agent per user as a systemd service, so every Rex session and
  # agent shares the keys loaded into it instead of starting its own.
  programs.ssh.startAgent = true;
  # Rex gives each terminal its own SSH_AUTH_SOCK, which pointed at no socket
  # when tried; point every shell at the worker agent instead, so agents keep
  # their keys without a client attached.
  environment.extraInit = ''
    export SSH_AUTH_SOCK="/run/user/$(id -u)/ssh-agent"
  '';

  # The agent forgets its keys when it restarts, on reboot or when a rebuild
  # changes openssh. The first interactive shell that finds it empty unlocks
  # 1Password with the account password and loads the keys: the login key and
  # the git signing key. A service account would need no password, but cannot
  # read the Private vault. The session token is passed explicitly:
  # `eval "$(op signin)"` succeeds on empty output, so a failed sign in would go
  # unnoticed. Needs `op account add --address my.1password.com` once.
  programs.zsh.interactiveShellInit = ''
    ssh-add -l >/dev/null 2>&1
    if [[ $? -eq 1 ]] && op account list 2>/dev/null | grep -q my.1password.com; then
      print "ssh-agent has no keys, unlocking 1Password to load the SSH keys (Ctrl-C skips)"
      if op_session=$(op signin --account my.1password.com --raw); then
        for op_item in 53crpwndysgu2nl5u4g2unpzti pi4h6ynrd7wflvvle2echnddru; do
          op read --account my.1password.com --session "$op_session" \
            "op://Private/$op_item/private key?ssh-format=openssh" | ssh-add -
        done
      else
        print "1Password sign in failed, no SSH key loaded"
      fi
      unset op_session op_item
    fi
  '';

  # Same identity as on the Mac. Commits are signed with the 1Password SSH
  # signing key, which git reaches through the agent above.
  programs.git = {
    enable = true;
    lfs.enable = true;
    config = {
      user = {
        name = "Wim Wenigerkind";
        email = "wim.wenigerkind@heptacom.de";
        signingkey = "key::ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC90FsBycEFKE5afD0IBZMRZ+fe4a6lIJssWvsBpits8";
      };
      gpg.format = "ssh";
      # Lets git verify the own signatures locally, `git log --show-signature`.
      gpg.ssh.allowedSignersFile = "${pkgs.writeText "allowed_signers" ''
        wim.wenigerkind@heptacom.de ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC90FsBycEFKE5afD0IBZMRZ+fe4a6lIJssWvsBpits8
      ''}";
      commit.gpgsign = true;
      init.defaultBranch = "main";
      core.autocrlf = "input";
    };
  };

  users.users.wim = {
    isNormalUser = true;
    description = "Wim Wenigerkind";
    extraGroups = [ "wheel" "docker" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGyxhQh+Qb2MirW1pmDETFQQU3vqomqN+nvDUJq8oFCG"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEqtPxLeJ9s52htW/LU8BNqJM9h5ud97bwW93WIQrjz+"
      "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBFLVX3Ag3dyzwONm0+fiZEfAPWaJpXSi1Ao+wmo+cW0RHLX1qlC5sOHkx1G1KP5BDCAG/AWA17YwpIHIMuW8Yak= rex@iPhone"
    ];
  };

  # Dotfiles from github.com/wimwenigerkind/dotfiles, linked read-only from the
  # store instead of stowed, so they follow the locked flake input. Update with
  # `nix flake update dotfiles` and a rebuild. ~/.config is created first, or
  # tmpfiles would create it owned by root.
  systemd.tmpfiles.rules = [
    "d /home/wim/.config 0755 wim users -"
    "L+ /home/wim/.zshrc - - - - ${inputs.dotfiles}/.zshrc"
    "L+ /home/wim/.zsh - - - - ${inputs.dotfiles}/.zsh"
    "L+ /home/wim/.tmux.conf - - - - ${inputs.dotfiles}/.tmux.conf"
    "L+ /home/wim/.vimrc - - - - ${inputs.dotfiles}/.vimrc"
    "L+ /home/wim/.config/starship.toml - - - - ${inputs.dotfiles}/.config/starship.toml"
    "d /home/wim/.config/atuin 0755 wim users -"
    "L+ /home/wim/.config/atuin/config.toml - - - - ${inputs.dotfiles}/.config/atuin/config.toml"
    "d /home/wim/dev 0755 wim users -"
    # Claude rules and skills live in the private github.com/wimwenigerkind/.claude,
    # which the store cannot fetch without a key. Clone it once by hand with
    # `git clone git@github.com:wimwenigerkind/.claude.git ~/.claude-config`;
    # L, not L+, so a real folder left there is never removed.
    "d /home/wim/.claude 0755 wim users -"
    "L /home/wim/.claude/rules - - - - /home/wim/.claude-config/rules"
    "L /home/wim/.claude/skills - - - - /home/wim/.claude-config/skills"
    # lazy.nvim writes lazy-lock.json into the config, so nvim comes from a
    # writable clone instead of the store:
    # `git clone https://github.com/wimwenigerkind/dotfiles.git ~/dotfiles`
    "L /home/wim/.config/nvim - - - - /home/wim/dotfiles/.config/nvim"
  ];

  # Mason downloads prebuilt language servers for generic Linux, which only
  # find their loader and libraries through nix-ld. Setting the libraries
  # replaces the default set, so icu for marksman is added to it.
  programs.nix-ld = {
    enable = true;
    libraries = options.programs.nix-ld.libraries.default ++ [ pkgs.icu ];
  };

  # Projects live in ~/dev here instead of ~/Development; goDev reads it.
  environment.variables.DEV_DIR = "/home/wim/dev";

  # Rex personal server as wim, kept running without a login so sessions
  # survive logouts and reboots. Clients reach it with `rex -S ssh://worker-cloud`,
  # so it opens no port.
  users.users.wim.linger = true;
  systemd.user.services.rex = {
    description = "Rex personal server";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = "${inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex}/bin/rex server run";
      Restart = "on-failure";
    };
  };

  virtualisation.docker = {
    enable = true;
    # Long running agents leave images and build cache behind.
    autoPrune.enable = true;
  };

  # wim has no password and logs in with keys only.
  security.sudo.wheelNeedsPassword = false;

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    claude-code
    inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex
    tmux
    bun
    htop
    atuin
    _1password-cli
    gh
    fzf
    go
    gnumake
    jq
    neovim
    nodejs
    lazygit
    kubectl
    k9s
    bat
    inputs.nur-wim.packages.${pkgs.stdenv.hostPlatform.system}.odoopack
    # LazyVim: search, treesitter parsers and Mason archives.
    ripgrep
    fd
    gcc
    tree-sitter
    unzip
    # Mason installs the language tools of the LazyVim extras with these.
    wget
    python3
    php84
    php84Packages.composer
    cargo
    jdk
  ];

  # Needed for `nixos-rebuild --target-host`, which copies unsigned store paths as wim.
  nix.settings.trusted-users = [ "wim" ];

  # Long running machine: keep the store from filling the disk.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Leave at the release of the first install, see `man configuration.nix`.
  system.stateVersion = "26.05";
}
