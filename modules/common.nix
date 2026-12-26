{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    vim
    git
    devenv
    zoxide
    fastfetch
    uv
    php84Extensions.zstd
    php84
    php84Packages.composer
    deployer
    go-task
    secretspec
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.trusted-users = [ "root" "wim.wenigerkind" ];

  programs.direnv = {
    enable = true;
    settings.global.hide_env_diff = true;
  };
}
