{ pkgs, lib, ... }:

let
  # Zoom par défaut du traitement de texte (Fichier > Paramètres avancés) :
  # -2 = ajuster à la largeur, -1 = ajuster à la page, sinon un pourcentage.
  zoomTexte = "175";

  # Le stockage local de l'éditeur (Chromium/CEF) est une base LevelDB :
  # clé « _file://\0\1<clé> », valeur « \1<texte> ».
  reglerStockage = pkgs.writers.writePython3 "onlyoffice-stockage"
    { libraries = [ pkgs.python3Packages.plyvel ]; }
    ''
      import sys
      import plyvel

      db = plyvel.DB(sys.argv[1], create_if_missing=True)
      cle = b"_file://\x00\x01de-settings-zoom"
      valeur = b"\x01" + sys.argv[2].encode()
      if db.get(cle) != valeur:
          db.put(cle, valeur)
          print("ONLYOFFICE : zoom par défaut réglé")
      db.close()
    '';
in
{
  home.packages = with pkgs; [ onlyoffice-desktopeditors ];

  # - barre de titre du système : la barre « maison » dessine un cadre avec marges
  #   tant que la fenêtre n'est pas maximisée, or Hyprland bloque la maximisation ;
  # - zoom par défaut à l'ouverture d'un document (zoomTexte).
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
      run ${reglerStockage} \
        "$HOME/.local/share/onlyoffice/desktopeditors/data/cache/Local Storage/leveldb" \
        ${lib.escapeShellArg zoomTexte}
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
}
