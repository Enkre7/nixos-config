{ pkgs, config, ... }:

{
  stylix.targets.vscode = {
    profileNames = [ "default" ];
    colors.enable = true;
    enable = true;
    fonts.enable = true;
  }; 
  programs.vscodium = {
    enable = true;
    package = pkgs.vscodium;
    mutableExtensionsDir = false;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      continue.continue
      jdinhlife.gruvbox
      ms-vscode.cpptools-extension-pack
      esbenp.prettier-vscode
      davidanson.vscode-markdownlint
      ms-ceintl.vscode-language-pack-fr
      ms-azuretools.vscode-docker
      jnoortheen.nix-ide
      bbenoist.nix
      ecmel.vscode-html-css
      christian-kohler.path-intellisense
      redhat.vscode-yaml
      redhat.vscode-xml
      zainchen.json
      pkief.material-icon-theme
      ms-vscode.powershell
      ms-vscode-remote.remote-containers
      eamodio.gitlens
      yzhang.markdown-all-in-one
      james-yu.latex-workshop
      streetsidesoftware.code-spell-checker
      ritwickdey.liveserver
      github.codespaces
    ];
    profiles.default.userSettings = {
      "window.zoomLevel" = 0;
      "workbench.startupEditor" = "newUntitledFile";
      "workbench.editor.enablePreview" = false;
      #"workbench.preferredDarkColorTheme" = "Gruvbox Dark Hard";
      #"workbench.preferredLightColorTheme" = "Gruvbox Light Hard";
      "window.autoDetectColorScheme" = false;
      "workbench.iconTheme" = "material-icon-theme";
      "editor.tabSize" = 2;
      "editor.insertSpaces" = true;
      "editor.detectIndentation" = true;
      "editor.minimap.enabled" = true;
      "editor.wordWrap" = "off";
      "editor.renderWhitespace" = "boundary";
      "editor.cursorBlinking" = "smooth";
      "editor.cursorSmoothCaretAnimation" = "on";
      "editor.formatOnSave" = true;
      "editor.linkedEditing" = true;
      "editor.bracketPairColorization.enabled" = true;
      "editor.guides.bracketPairs" = true;
      "editor.suggest.showKeywords" = true;
      "editor.suggestSelection" = "first";
      "editor.inlineSuggest.enabled" = true;
      "redhat.telemetry.enabled" = false;
      "files.autoSave" = "off";
      "cSpell.language" = "en;fr";
      "security.allowedUNCHosts" = [];
      "git.terminalAuthentication" = true;
      "nix.serverPath" = "nixd";
      "nix.enableLanguageServer" = true;
      "nix.serverSettings.nixd" = {
        "formatting.command" = [ "nixfmt" ];
      };
      "options" = {
        "nixos.expr" = "(builtins.getFlake ${config.flakePath}).nixosConfigurations.${config.hostname}.options";
        "home_manager.expr" = "(builtins.getFlake ${config.flakePath}).homeConfigurations.${config.hostname}.options";
      };
      "terminal.integrated.defaultProfile.linux" = "bash";
      "terminal.integrated.cursorBlinking" = true;
      "explorer.confirmDelete" = false;
      "explorer.confirmDragAndDrop" = false;
      "files.trimTrailingWhitespace" = true;
      "files.insertFinalNewline" = true;
      # fichiers .txt : réglages de texte, pas de code (retour à la ligne, aucune retouche à l'enregistrement)
      "[plaintext]" = {
        "editor.wordWrap" = "on";
        "editor.formatOnSave" = false;
        "files.trimTrailingWhitespace" = false;
        "files.insertFinalNewline" = false;
        "editor.renderWhitespace" = "none";
        "editor.minimap.enabled" = false;
      };
      "files.exclude" = {
        "**/.git" = true;
        "**/.DS_Store" = true;
        "**/node_modules" = true;
        "**/.direnv" = true;
        "**/result" = true;
      };
      "search.exclude" = {
        "**/node_modules" = true;
        "**/bower_components" = true;
        "**/.direnv" = true;
        "**/result" = true;
      };
      "git.enableSmartCommit" = true;
      "git.confirmSync" = false;
      "git.autofetch" = true;
      "telemetry.telemetryLevel" = "off";
      "update.mode" = "none";
      "extensions.autoCheckUpdates" = false;
      "extensions.autoUpdate" = false;
      "[nix]" = {
        "editor.tabSize" = 2;
        "editor.formatOnSave" = true;
      };
      "[javascript]" = {
        "editor.defaultFormatter" = "vscode.typescript-language-features";
      };
      "breadcrumbs.enabled" = true;
      "workbench.list.smoothScrolling" = true;
      "editor.smoothScrolling" = true;
    };
  };

  xdg.mimeApps.defaultApplications = {
    "text/plain" = "codium.desktop";
    "text/html" = "codium.desktop";
    "text/css" = "codium.desktop";
    "application/javascript" = "codium.desktop";
    "application/typescript" = "codium.desktop";
    "application/json" = "codium.desktop";
    "application/x-python-code" = "codium.desktop";
    "application/xml" = "codium.desktop";
    "text/x-shellscript" = "codium.desktop";
    "text/x-csrc" = "codium.desktop";
    "text/x-c++src" = "codium.desktop";
    "text/markdown" = "codium.desktop";
    "text/x-nix" = "codium.desktop";
    "application/xhtml+xml" = "codium.desktop";
    "application/x-sh" = "codium.desktop";
    "text/x-yaml" = "codium.desktop";
    "application/x-yaml" = "codium.desktop";
    "text/x-dockerfile" = "codium.desktop";
    "text/x-makefile" = "codium.desktop";
    "text/x-script.python" = "codium.desktop";
    "text/x-java" = "codium.desktop";
    "text/x-go" = "codium.desktop";
    "text/x-rust" = "codium.desktop";
    "text/x-toml" = "codium.desktop";
    "text/x-ini" = "codium.desktop";
    "text/x-lua" = "codium.desktop";
    "text/x-php" = "codium.desktop";
    "text/x-ruby" = "codium.desktop";
    "text/x-tex" = "codium.desktop";
    "text/csv" = "codium.desktop";
    "text/x-log" = "codium.desktop";
    "text/x-patch" = "codium.desktop";
    "application/x-perl" = "codium.desktop";
  };

  home.sessionVariables = {
    GNOME_KEYRING_CONTROL = "/run/user/1000/keyring";
  };
}
