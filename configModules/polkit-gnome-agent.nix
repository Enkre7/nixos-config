{ pkgs, ... }:

{
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome-authentication-agent-1";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];  # pas wants : redémarré après une déconnexion, il relançait toute la session (uwsm refusait ensuite la connexion)
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  # pas de polkit_gnome dans systemPackages : son .desktop d'autostart XDG faisait lancer un 2e agent par uwsm,
  # et ce service-ci échouait (« An authentication agent already exists »)
}
