{ inputs, ... }:

# Journaux centralisés : envoie le journal système (journald) au Loki du homelab avec Grafana Alloy.
# - L'adresse de Loki vient du dépôt PRIVÉ (inputs.secrets → lokiPushUrl).
# - Hors du réseau (portable), Alloy réessaie et reprend là où il s'était arrêté (position gardée dans /var/lib/alloy).
let
  secrets = import "${inputs.secrets}/secrets.nix";
in
{
  services.alloy.enable = true;

  # Lecture du journal système complet
  systemd.services.alloy.serviceConfig.SupplementaryGroups = [ "systemd-journal" ];

  environment.etc."alloy/journal.alloy".text = ''
    loki.write "central" {
      endpoint {
        url = "${secrets.lokiPushUrl}"
      }
      external_labels = { host = constants.hostname }
    }

    loki.relabel "journal" {
      forward_to = []
      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }
      rule {
        source_labels = ["__journal_syslog_identifier"]
        target_label  = "ident"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "level"
      }
    }

    loki.source.journal "systeme" {
      max_age       = "24h"
      relabel_rules = loki.relabel.journal.rules
      labels        = { job = "journal" }
      forward_to    = [loki.write.central.receiver]
    }
  '';
}
