{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  packages = with pkgs; [
    zig
    pkg-config
    libGL
    wayland
    wayland-scanner
    wayland-protocols
    libxkbcommon
  ];
}
