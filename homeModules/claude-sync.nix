{ config, lib, pkgs, ... }:

# Synchro de Claude Code entre promethium et zirconium par Nextcloud (~/Nextcloud/INFORMATIQUE/Claude) :
#  - memoire/ : les notes persistantes. ~/.claude/projects/-home-enkre/memory devient un lien vers ce dossier ;
#  - reglages/ : copies de settings.json, CLAUDE.md et keybindings.json. Ces fichiers restent de vrais fichiers
#    dans ~/.claude (Claude Code les réécrit en remplaçant le fichier, ce qui casserait un lien) : un service
#    recopie le plus récent des deux côtés à chaque modification.
# Identifiants, historique, conversations et caches restent propres à chaque machine.
# Sur zirconium, la mémoire de la session Remote Control (~/claude-distant) pointe aussi vers memoire/.
let
  home = config.home.homeDirectory;
  nextcloud = "${home}/Nextcloud";
  partage = "${nextcloud}/INFORMATIQUE/Claude";
  memoireNc = "${partage}/memoire";
  reglagesNc = "${partage}/reglages";
  memoires = [ "${home}/.claude/projects/-home-enkre/memory" ]
    ++ lib.optionals (config.hostname == "zirconium") [
      "${home}/.claude/projects/-home-enkre-claude-distant/memory"
    ];
  reglages = [ "settings.json" "CLAUDE.md" "keybindings.json" ];

  synchroReglages = pkgs.writeShellScript "claude-reglages-sync" ''
    set -eu
    [ -d "${nextcloud}" ] || exit 0
    mkdir -p "${reglagesNc}"
    for f in ${lib.escapeShellArgs reglages}; do
      l="${home}/.claude/$f"; n="${reglagesNc}/$f"
      if [ -f "$l" ] && { [ ! -f "$n" ] || [ "$l" -nt "$n" ]; }; then
        cp -p "$l" "$n.tmp" && mv "$n.tmp" "$n"
      elif [ -f "$n" ] && { [ ! -f "$l" ] || [ "$n" -nt "$l" ]; }; then
        cp -p "$n" "$l.tmp" && mv "$l.tmp" "$l"
      fi
    done
  '';
in
{
  # Mémoire : fusion de l'ancien dossier local dans Nextcloud (sans rien écraser), puis lien.
  # Rien n'est fait tant que le client Nextcloud n'a pas initialisé ~/Nextcloud.
  home.activation.claudeMemoire = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ls "${nextcloud}"/.sync_*.db >/dev/null 2>&1; then
      run mkdir -p "${memoireNc}" "${reglagesNc}"
      for d in ${lib.escapeShellArgs memoires}; do
        if [ -d "$d" ] && [ ! -L "$d" ]; then
          for f in "$d"/* "$d"/.[!.]*; do
            [ -e "$f" ] || continue
            b=$(basename "$f")
            case "$b" in .stfolder|.stignore|.stversions|*.sync-conflict-*) continue ;; esac
            if [ ! -e "${memoireNc}/$b" ]; then
              run cp -a "$f" "${memoireNc}/$b"
            elif ! cmp -s "$f" "${memoireNc}/$b"; then
              run cp -a "$f" "${memoireNc}/$b.depuis-${config.hostname}"
            fi
          done
          run mv "$d" "$d.avant-nextcloud"
        fi
        if [ -L "$d" ] && [ "$(readlink "$d")" != "${memoireNc}" ]; then
          run rm "$d"
        fi
        if [ ! -e "$d" ]; then
          run mkdir -p "$(dirname "$d")"
          run ln -s "${memoireNc}" "$d"
        fi
      done
    else
      echo "claude-sync : ~/Nextcloud pas encore synchronisé, mémoire Claude laissée en local" >&2
    fi
    # Restes de l'ancienne synchro Syncthing
    run rm -rf "${home}/.claude/.stfolder" "${home}/.claude/.stignore" "${home}/.claude/.stversions" \
      "${home}/.local/state/syncthing" "${home}/.config/syncthing"
  '';

  systemd.user.services.claude-reglages-sync = {
    Unit.Description = "Copie des réglages Claude Code vers/depuis Nextcloud";
    Service = { Type = "oneshot"; ExecStart = "${synchroReglages}"; };
  };
  systemd.user.paths.claude-reglages-sync = {
    Unit.Description = "Surveille les réglages Claude Code (local et Nextcloud)";
    Path.PathChanged = map (f: "${home}/.claude/${f}") reglages ++ map (f: "${reglagesNc}/${f}") reglages;
    Install.WantedBy = [ "default.target" ];
  };
  systemd.user.timers.claude-reglages-sync = {
    Unit.Description = "Rattrapage périodique des réglages Claude Code";
    Timer = { OnStartupSec = "1min"; OnUnitActiveSec = "10min"; };
    Install.WantedBy = [ "timers.target" ];
  };
}
