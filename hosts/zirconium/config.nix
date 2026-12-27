{ config, pkgs, lib, inputs, ... }: 

{
  imports = [
  # Core
    inputs.home-manager.nixosModules.default
    ./variables.nix
    ./disko-ia.nix
    ../../configModules/nixos.nix
    ../../configModules/hardware.nix
    ../../configModules/users.nix
  # Boot & security
    #../../configModules/lanzaboote.nix
    ../../configModules/security.nix
    ../../configModules/polkit-gnome-agent.nix
    ../../configModules/yubikey.nix
    #../../configModules/impermanence.nix
  # Networking
    ../../configModules/networking.nix
    ../../configModules/tailscale.nix
    ../../configModules/logs.nix
    ../../configModules/mullvad-vpn.nix
  # Hardware management
    ../../configModules/battery.nix
    ../../configModules/audio.nix
    ../../configModules/graphics.nix
    ../../configModules/printing.nix
    ../../configModules/rgb.nix
    ../../configModules/coolercontrol.nix
    ../../configModules/coolerdash.nix
  # Virtualization
    ../../configModules/virtualisation.nix
    ../../configModules/docker.nix
  # Desktop environment
    ../../configModules/locale.nix
    ../../configModules/shell.nix
    ../../configModules/terminal.nix
    ../../configModules/greetd.nix
    ../../configModules/wayland.nix    
    ../../configModules/hyprland.nix
    #../../configModules/sway.nix
    #../../configModules/niri.nix
    ../../configModules/stylix.nix
    ../../configModules/file-manager.nix
  # Applications & services
    ../../configModules/chromium.nix
    ../../configModules/games.nix
    #../../configModules/adb.nix
];
  
  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users.${config.user} = import ./home.nix;
    backupFileExtension = "backup-" + pkgs.lib.readFile "${pkgs.runCommand "timestamp" {} "echo -n `date '+%Y%m%d%H%M%S'` > $out"}";
  };  

  # Debug
  #stylix.enable = lib.mkForce false;
  #stylix.autoEnable = lib.mkForce false;
  
  # Host specific settings
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usb_storage"
    "usbhid"
    "sd_mod"  
  ];
  boot.initrd.kernelModules = [ "dm-snapshot" ];

  # Faulty RAM: Memtest86+ errors (data bit 48) between 0x1d93c20b0 and 0x1da9175b0.
  # Keep Linux off the surrounding 256 MiB (0x1d0000000-0x1dfffffff) until the DIMM is replaced.
  boot.kernelParams = [ "memmap=256M$0x1d0000000" ];

  # Local AI (~/Projects/ia-locale): GPU access from rootless Docker containers through CDI
  # (docker run --device nvidia.com/gpu=all)
  hardware.nvidia-container-toolkit.enable = true;
  # Strata mlocks its expert tables in RAM (and stops itself before starving the system);
  # the 8 MiB default left them unlocked. Raise the hard limit of the user manager, then of rootless dockerd.
  systemd.services."user@".serviceConfig.LimitMEMLOCK = "infinity";
  systemd.user.services.docker.serviceConfig.LimitMEMLOCK = "infinity";

  # Remote access (from promethium or the phone)
  # - power-on: Wake-on-LAN magic packet on the onboard 2.5 GbE port, RTL8125B (BIOS: ErP off, "Resume by PCI-E device" on)
  # - Claude Code: session started at boot in tmux « claude » with Remote Control
  #   (claude.ai/code or the Claude app), in ~/claude-distant (trusted once), or over SSH: ssh zirconium -t tmux attach -t claude
  networking.interfaces.enp42s0.wakeOnLan.enable = true;
  # - no sleep: a suspended machine is unreachable remotely (power-on is done from off by WoL)
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
    suspend-then-hibernate.enable = false;
  };
  environment.systemPackages = [ pkgs.tmux ];
  users.users.${config.user}.linger = true;
  systemd.user.services.claude-remote = let
    # The user manager cannot wait for the system's network-online.target: claude started before
    # the network had an address and Remote Control failed ("Session creation failed"). Wait for the API first.
    claudeRemoteSession = pkgs.writeShellScript "claude-remote-session" ''
      export PATH=$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/run/wrappers/bin:/run/current-system/sw/bin:$PATH
      for _ in $(seq 120); do
        ${pkgs.curl}/bin/curl -so /dev/null -m 5 https://api.anthropic.com && break
        sleep 5
      done
      claude --remote-control zirconium
      exec zsh -l
    '';
  in {
    description = "Claude Code with Remote Control (tmux session « claude »)";
    wantedBy = [ "default.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    unitConfig.ConditionUser = config.user;
    # tmux server in the foreground (-D) as the main process: with Type=forking the server died at once.
    # PATH is set explicitly: the user manager's minimal PATH is not fixed by zsh -l (__NIXOS_SET_ENVIRONMENT_DONE).
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.tmux}/bin/tmux -D";
      # Without this folder tmux falls back to ~, whose trust prompt (never persisted for ~) blocks Remote Control.
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/claude-distant";
      ExecStartPost = "${pkgs.bash}/bin/bash -c \"sleep 1; ${pkgs.tmux}/bin/tmux new-session -d -s claude -c %h/claude-distant '/run/current-system/sw/bin/zsh -lc ${claudeRemoteSession}'\"";
      ExecStop = "${pkgs.tmux}/bin/tmux kill-server";
      Restart = "on-failure";
    };
  };

  environment.sessionVariables = {
    LC_ALL = "fr_FR.UTF-8";
    LANG = "fr_FR.UTF-8";
  };
}
