{ config, lib, ... }:

# Synchro bidirectionnelle de Claude Code entre promethium et zirconium (Syncthing, Tailscale seulement) :
#  - « claude-memoire » : les notes persistantes (~/.claude/projects/-home-enkre/memory) ;
#  - « claude-reglages » : settings.json, CLAUDE.md, keybindings.json à la racine de ~/.claude.
# Identifiants, historique, conversations et caches restent propres à chaque machine.
# Sur zirconium, la session Remote Control (~/claude-distant) a son propre dossier mémoire :
# il devient un lien vers celui de ~ pour que toutes les sessions partagent les mêmes notes.
let
  home = config.home.homeDirectory;
  memoire = "${home}/.claude/projects/-home-enkre/memory";
  appareils = {
    promethium = { id = "WEXVTII-VT6E27C-FPTCUCK-YTBW7WT-FFF7LN6-PZZMYF6-WQAQLMO-4DO6DQL"; ip = "100.78.177.107"; };
    zirconium = { id = "IHPICBO-QOPSSHO-UXYK745-XUA6ULH-EEDKSKH-OGR6LKN-K5HV2XO-YD7VIA2"; ip = "100.111.18.43"; };
  };
  autres = lib.filterAttrs (n: _: n != config.hostname) appareils;
  dossiersDistants = lib.optionals (config.hostname == "zirconium") [
    "${home}/.claude/projects/-home-enkre-claude-distant/memory"
  ];
in
{
  services.syncthing = {
    enable = true;
    overrideDevices = true;
    overrideFolders = true;
    settings = {
      options = {
        # Uniquement entre nos machines, en direct sur Tailscale : ni découverte publique, ni relais.
        listenAddresses = [ "tcp://0.0.0.0:22000" ];
        globalAnnounceEnabled = false;
        localAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        urAccepted = -1;
      };
      devices = lib.mapAttrs (nom: a: {
        name = nom;
        id = a.id;
        addresses = [ "tcp://${a.ip}:22000" ];
      }) autres;
      folders = {
        claude-memoire = {
          label = "Claude : mémoire";
          path = memoire;
          devices = lib.attrNames autres;
          versioning = { type = "trashcan"; params.cleanoutDays = "30"; };
        };
        claude-reglages = {
          label = "Claude : réglages";
          path = "${home}/.claude";
          devices = lib.attrNames autres;
          versioning = { type = "trashcan"; params.cleanoutDays = "30"; };
          ignorePatterns = [
            "!/settings.json"
            "!/CLAUDE.md"
            "!/keybindings.json"
            "*"
          ];
        };
      };
    };
  };

  # Avant le démarrage de Syncthing : dossier mémoire présent, et sur zirconium, mémoire de la session
  # distante fusionnée dans celle de ~ (sans rien écraser) puis remplacée par un lien.
  home.activation.claudeMemoire = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
    run mkdir -p "${memoire}"
    for d in ${lib.escapeShellArgs dossiersDistants}; do
      if [ -d "$d" ] && [ ! -L "$d" ]; then
        for f in "$d"/* "$d"/.[!.]*; do
          [ -e "$f" ] || continue
          b=$(basename "$f")
          if [ ! -e "${memoire}/$b" ]; then
            run cp -a "$f" "${memoire}/$b"
          elif ! cmp -s "$f" "${memoire}/$b"; then
            run cp -a "$f" "${memoire}/$b.depuis-claude-distant"
          fi
        done
        run mv "$d" "$d.avant-synchro"
      fi
      if [ ! -e "$d" ]; then
        run mkdir -p "$(dirname "$d")"
        run ln -s "${memoire}" "$d"
      fi
    done
  '';
}
