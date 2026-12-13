{ config, pkgs, lib, ... }:

let
  cfg = config.onlyoffice;

  # Zoom par défaut du traitement de texte (Fichier > Paramètres avancés) :
  # -2 = ajuster à la largeur, -1 = ajuster à la page, sinon un pourcentage.
  zoomTexte = "100";

  # - stockage local de l'éditeur (Chromium/CEF) = base LevelDB :
  #   clé « _file://\0\1<clé> », valeur « \1<texte> » ;
  # - échelle de l'interface = champ « uiscaling » du JSON encodé en base64
  #   dans la ligne appdata=@ByteArray(...) de DesktopEditors.conf.
  regler = pkgs.writers.writePython3 "onlyoffice-reglages"
    { libraries = [ pkgs.python3Packages.plyvel ]; }
    ''
      import base64
      import json
      import os
      import re
      import sys
      import xml.etree.ElementTree as ET
      import plyvel

      base, zoom, conf, echelle = sys.argv[1:5]

      db = plyvel.DB(base, create_if_missing=True)
      cle = b"_file://\x00\x01de-settings-zoom"
      valeur = b"\x01" + zoom.encode()
      if db.get(cle) != valeur:
          db.put(cle, valeur)
          print("ONLYOFFICE : zoom par défaut réglé")
      db.close()

      if echelle:
          with open(conf) as f:
              texte = f.read()
          motif = r'^appdata="?@ByteArray\(([^)]*)\)"?$'
          m = re.search(motif, texte, re.M)
          donnees = json.loads(base64.b64decode(m.group(1))) if m else {}
          if donnees.get("uiscaling") != echelle:
              donnees["uiscaling"] = echelle
              brut = json.dumps(donnees, separators=(",", ":")).encode()
              ligne = "appdata=@ByteArray(%s)" % base64.b64encode(brut).decode()
              if m:
                  texte = texte[:m.start()] + ligne + texte[m.end():]
              else:
                  tete = "[General]\n"
                  texte = texte.replace(tete, tete + ligne + "\n", 1)
              with open(conf, "w") as f:
                  f.write(texte)
              print("ONLYOFFICE : échelle de l'interface réglée (appdata)")

          # L'échelle réellement appliquée au démarrage : force-scale dans
          # settings.xml, ignorée si system-scale vaut 1 (choix « Auto »).
          chemin = os.path.join(os.path.dirname(base), "..", "..",
                                "settings.xml")
          try:
              racine = ET.parse(chemin).getroot()
          except (OSError, ET.ParseError):
              racine = ET.Element("Settings")
          voulu = {"system-scale": "0",
                   "force-scale": "%g" % (int(echelle) / 100)}
          change = False
          for nom, val in voulu.items():
              noeud = racine.find(nom)
              if noeud is None:
                  noeud = ET.SubElement(racine, nom)
              if noeud.text != val:
                  noeud.text = val
                  change = True
          if change:
              ET.ElementTree(racine).write(chemin, encoding="unicode")
              print("ONLYOFFICE : échelle de l'interface réglée (settings)")
    '';
in
{
  options.onlyoffice.uiScaling = lib.mkOption {
    type = lib.types.str;
    default = "";
    example = "175";
    description = "Échelle de l'interface d'ONLYOFFICE en % (vide = laisser le réglage de l'application).";
  };

  config = {
    home.packages = with pkgs; [ onlyoffice-desktopeditors ];

    # - barre de titre du système : la barre « maison » dessine un cadre avec marges
    #   tant que la fenêtre n'est pas maximisée, or Hyprland bloque la maximisation ;
    # - zoom par défaut à l'ouverture d'un document (zoomTexte) ;
    # - échelle de l'interface (onlyoffice.uiScaling, par machine).
    # Appliqué seulement si ONLYOFFICE est fermé (il verrouille sa base et réécrit sa conf).
    home.activation.onlyofficeReglages = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if ${pkgs.procps}/bin/pgrep -u "$USER" -f '/DesktopEditors( |$)' >/dev/null; then
        echo "ONLYOFFICE ouvert : réglages appliqués au prochain rebuild"
      else
        conf="$HOME/.config/onlyoffice/DesktopEditors.conf"
        run mkdir -p "$(dirname "$conf")"
        [ -f "$conf" ] || run sh -c 'printf "[General]\n" > "$1"' _ "$conf"
        if grep -q '^titlebar=' "$conf"; then
          run sed -i 's/^titlebar=.*/titlebar=system/' "$conf"
        else
          run sed -i '/^\[General\]/a titlebar=system' "$conf"
        fi
        run ${regler} \
          "$HOME/.local/share/onlyoffice/desktopeditors/data/cache/Local Storage/leveldb" \
          ${lib.escapeShellArg zoomTexte} "$conf" ${lib.escapeShellArg cfg.uiScaling}
      fi
    '';

    xdg.mimeApps.defaultApplications = {
      "application/vnd.oasis.opendocument.presentation" = "onlyoffice";
      "application/vnd.oasis.opendocument.spreadsheet" = "onlyoffice";
      "application/vnd.oasis.opendocument.text" = "onlyoffice";
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "onlyoffice";
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = "onlyoffice";
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" = "onlyoffice";
      "application/msword" = "onlyoffice";
      "application/vnd.ms-excel" = "onlyoffice";
      "application/vnd.ms-powerpoint" = "onlyoffice";
      "application/vnd.ms-fontobject" = "onlyoffice";
      "application/rtf" = "onlyoffice";
      "text/csv" = "onlyoffice";
    };
  };
}
