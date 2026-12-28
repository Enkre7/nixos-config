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
    ../../homeModules/rustdesk.nix
    ../../homeModules/ha-pc.nix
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
  onlyoffice.uiScaling = "175";
  wayland.windowManager.hyprland.settings = {
    monitor = lib.mkForce [
      { output = ""; mode = "preferred"; position = "auto"; scale = 1.67; }
    ];
    # Razer Huntsman Elite : molette de volume désactivée (interface 2 du clavier = touches volume +/- seulement ;
    # le bouton de la molette, les touches multimédia et le clavier sont sur les autres interfaces)
    device = [
      { name = "razer-razer-huntsman-elite-3"; enabled = false; }
    ];
  }; 
 
  xsession.numlock.enable = true;
  programs.firefox.profiles.${config.user}.settings = {
    "layout.css.devPixelsPerPx" = "1.6";
  };

  home.packages = with pkgs; [
    # IA locale (~/Projects/ia-locale, docker rootless) : ia start | stop | restart | status | logs
    (writeShellScriptBin "ia" ''
      compose() { docker compose -f "$HOME/Projects/ia-locale/compose.yaml" "$@"; }
      case "''${1:-status}" in
        start|on)
          compose up -d && echo "IA démarrée : http://localhost:3000 (premier message un peu lent : chargement du modèle)" ;;
        stop|off)
          compose --profile manuel stop && echo "IA arrêtée (carte graphique et RAM libérées ; ne redémarre pas au boot)" ;;
        restart)
          compose --profile manuel stop && compose up -d && echo "IA redémarrée : http://localhost:3000" ;;
        status)
          compose --profile manuel ps --format 'table {{.Name}}\t{{.Status}}'
          nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader 2>/dev/null | sed 's/^/GPU : /' ;;
        logs)
          compose logs -f --tail 50 "''${2:-llama-swap}" ;;
        modele)
          shift; exec "$HOME/Projects/ia-locale/modeles/ia-modele" "$@" ;;
        *)
          echo "usage : ia [start|stop|restart|status|logs [service]|modele ...]"; exit 1 ;;
      esac
    '')
    inputs.nixpkgs-epingle.legacyPackages.${pkgs.stdenv.hostPlatform.system}.drawio   # épinglé (flake.nix, 28/12)
    inputs.nixpkgs-epingle.legacyPackages.${pkgs.stdenv.hostPlatform.system}.prusa-slicer   # épinglé (flake.nix, 28/12)
    r2modman
    portfolio
    gnome-calculator
    #protonvpn-gui
  ];
}
