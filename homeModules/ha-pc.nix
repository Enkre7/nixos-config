{ pkgs, ... }:

# Pont MQTT vers le Home Assistant de Quincieux (Mosquitto du Pi, compte HA « mqtt_<hôte> ») : interrupteur
# « Affichage » (les trois d'un coup), lumière « LED RGB »
# (OpenRGB), interrupteur « Écran » (veille DPMS Hyprland) et luminosité « Écran Kraken » (API CoolerControl,
# jeton d'accès dans ~/.config/coolercontrol/token ; sans jeton, pas d'entité), découverts
# automatiquement dans HA. Mot de passe hors du store : ~/.config/homeassistant/mqtt-<hôte> (600).
let
  python = pkgs.python3.withPackages (p: [ p.paho-mqtt ]);
in
{
  systemd.user.services.ha-pc = {
    Unit = {
      Description = "Pont MQTT Home Assistant (LED RGB, écran)";
      After = [ "graphical-session.target" "network-online.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionPathExists = "%h/.config/homeassistant/mqtt-%H";
    };
    Service = {
      # remplace le pont lancé à la main avant la première application de cette configuration
      ExecStartPre = "-/run/current-system/sw/bin/systemctl --user stop ha-pc-provisoire.service";
      ExecStart = "${python}/bin/python3 ${./ha-pc.py}";
      Environment = [
        "PYTHONUNBUFFERED=1"
        "PATH=/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin"
      ];
      Restart = "always";
      RestartSec = 15;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
