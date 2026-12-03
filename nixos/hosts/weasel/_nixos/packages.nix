{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    gnupg
    gnumake
    gcc
    pkg-config
    autoconf
  ];
}
