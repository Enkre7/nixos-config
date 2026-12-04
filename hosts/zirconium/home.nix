{ config, pkgs, lib, inputs, vars, ... }:

{
  imports = [
  # Core
    ./variables.nix
    ../../homeModules/stylix.nix
    #../../homeModules/impermanence.nix
    ../../homeModules/nix-index.nix  
  # Desktop Environment
    #../../homeModules/hyprland2.nix
    ../../homeModules/hyprland-noctalia.nix
    ../../homeModules/noctalia.nix
    #../../homeModules/sway.nix
    #../../homeModules/niri.nix
    #../../homeModules/hyprlock.nix
    #../../homeModules/swayidle.nix
    #../../homeModules/waybar.nix
    #../../homeModules/wlogout.nix
    #../../homeModules/wofi.nix
    #../../homeModules/rofi.nix
    #../../homeModules/swaync.nix
    #../../homeModules/light.nix
  # Terminal & Shell
    ../../homeModules/terminal.nix
    ../../homeModules/shell.nix
  # Networking
    ../../homeModules/ssh.nix
    ../../homeModules/kdeconnect.nix
  # Development
    ../../homeModules/git.nix
    ../../homeModules/keyring.nix
    ../../homeModules/vscode.nix
    #../../homeModules/tex.nix
  # Media & Files
    ../../homeModules/xdg.nix
    ../../homeModules/file-templates.nix
    ../../homeModules/mpv.nix
    ../../homeModules/qimgv.nix
    ../../homeModules/lf.nix
    ../../homeModules/capture.nix  
  # Applications
    ../../homeModules/vesktop.nix
    ../../homeModules/nextcloud-client.nix
    ../../homeModules/claude-sync.nix
    ../../homeModules/obsidian.nix
    ../../homeModules/luciole.nix
    #../../homeModules/floorp.nix
    ../../homeModules/firefox.nix
    #../../homeModules/chromium.nix
    #../../homeModules/libreoffice.nix
    ../../homeModules/onlyoffice.nix
    ../../homeModules/minecraft.nix
    #../../homeModules/lutris.nix
  ];
  
  programs.home-manager.enable = true;
  home.username = config.user;
  home.homeDirectory = "/home/${config.user}";
  home.stateVersion = config.stateVersion;
  nixpkgs.config.allowUnfreePredicate = _: true;  

  # Debug
  #stylix.enable = lib.mkForce false;
  nixpkgs.config.permittedInsecurePackages = [
    "pnpm-10.29.2"
  ];

  # Host specific settings
  obsidian.scale = "1.67";
  wayland.windowManager.hyprland.settings = {
    monitor = lib.mkForce [
      { output = ""; mode = "preferred"; position = "auto"; scale = 1.67; }
    ];
  }; 
 
  xsession.numlock.enable = true;
  programs.firefox.profiles.${config.user}.settings = {
    "layout.css.devPixelsPerPx" = "1.6";
  };

  home.packages = with pkgs; [
    drawio
    prusa-slicer
    r2modman
    portfolio
    gnome-calculator
    #protonvpn-gui
  ];
}
