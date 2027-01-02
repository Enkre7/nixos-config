{
  config,
  pkgs,
  inputs,
  ...
}:

let
  stylix = config.lib.stylix.colors.withHashtag;
in
{
  stylix.targets.firefox.profileNames = [ "${config.user}" ];
  stylix.targets.firefox.colorTheme.enable = true;
  programs.firefox = {
    enable = true;
    configPath = "${config.xdg.configHome}/mozilla/firefox";
    languagePacks = [ "fr" "en-US" ];
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DontCheckDefaultBrowser = true;
      DisablePocket = true;
      SearchBar = "unified"; # alternative: "separate"
      OfferToSaveLoginsDefault = false;
      PasswordManagerEnabled = false;
      AutofillCreditCardEnabled = false;
      FirefoxSuggest.SponsoredSuggestions = false;
      ExtensionSettings = {
        "uBlock0@raymondhill.net".private_browsing = true;
        "CookieAutoDelete@kennydo.com".private_browsing = true;
        "CanvasBlocker@kkapsner.de".private_browsing = true;
        "jid1-MnnxcxisBPnSXQ@jetpack".private_browsing = true;
        "{96ef5869-e3ba-4d21-b86e-21b163096400}".private_browsing = true;
        "{2cf5dbed-78fe-4bd5-9524-38fdf837be98}".private_browsing = true;
        "{762f9885-5a13-4abd-9c77-433dcd38b8fd}".private_browsing = true;
        "{a6c4a591-f1b2-4f03-b3ff-767e5bedf4e7}".private_browsing = true;
      };
    };

    profiles.${config.user} = {
      isDefault = true;
      search.engines = {
        "Nix Packages" = {
          urls = [
            {
              template = "https://search.nixos.org/packages";
              params = [
                {
                  name = "type";
                  value = "packages";
                }
                {
                  name = "query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];
          icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
          definedAliases = [ "@np" ];
        };
        "Nix Packages Issues" = {
          urls = [
            { template = "https://github.com/NixOS/nixpkgs/issues?q=is%3Aissue state%3Aopen {searchTerms}"; }
          ];
          icon = "https://wiki.nixos.org/nixos.png";
          updateInterval = 24 * 60 * 60 * 1000; # every day
          definedAliases = [ "@npi" ];
        };
        "NixOS Wiki" = {
          urls = [ { template = "https://wiki.nixos.org/w/index.php?search={searchTerms}"; } ];
          icon = "https://wiki.nixos.org/nixos.png";
          updateInterval = 24 * 60 * 60 * 1000; # every day
          definedAliases = [ "@nw" ];
        };
        "MyNixOS" = {
          urls = [ { template = "https://mynixos.com/search?q={searchTerms}"; } ];
          icon = "https://nixos.wiki/favicon.png";
          updateInterval = 24 * 60 * 60 * 1000; # every day
          definedAliases = [ "@mn" ];
        };
        "SearXNG" = {
          urls = [ { template = "https://${config.searxngURL}/search?q={searchTerms}"; } ];
          icon = "https://raw.githubusercontent.com/searxng/searxng/master/src/brand/searxng-wordmark.svg";
          updateInterval = 24 * 60 * 60 * 1000; # every day
          definedAliases = [
            "@searxng"
            "@sx"
          ];
        };
        "ProtonDB" = {
          urls = [ { template = "https://www.protondb.com/search?q={searchTerms}"; } ];
          icon = "https://www.iconarchive.com/download/i150669/simpleicons-team/simple/protondb.svg";
          updateInterval = 24 * 60 * 60 * 1000; # every day
          definedAliases = [
            "@protondb"
            "@pr"
          ];
        };
        bing.metaData.hidden = true;
        "Startpage".metaData.hidden = true;
        "You.com".metaData.hidden = true;
        google.metaData.alias = "@g";
      };
      search.force = true;
      search.default = "ddg";
      search.privateDefault = "ddg";
      search.order = [
        "ddg"
        "SearXNG"
        "google"
      ];

      # To display extentions: nix flake show "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons"
      extensions.packages = with inputs.firefox-addons.packages."x86_64-linux"; [
        bitwarden
        canvasblocker
        cookie-autodelete
        darkreader
        ublock-origin
        user-agent-string-switcher
        privacy-badger
        privacy-settings
        sponsorblock
        return-youtube-dislikes
        youtube-no-translation
        translate-web-pages
      ];
      extensions.force = true;
      settings = {
        "widget.use-xdg-desktop-portal.file-picker" = 1; # Luciole file picker
        # Open site pop-ups in new tabs instead of windows
        "browser.link.open_newwindow" = 3;
        "browser.link.open_newwindow.restriction" = 0;

        # Force French language
        "intl.accept_languages" = "fr-FR, fr, en-US, en";
        "intl.locale.requested" = "fr";

        # DDNS
        "network.trr.mode" = 2;
        "network.trr.uri" = " https://dns.nextdns.io/89e3d4/Firefox"; 

        # Firefox Sync-server
        "identity.sync.tokenserver.uri" = "https://${config.firefoxSyncURL}/1.0/sync/1.5";
        "identity.fxaccounts.useSessionTokensForOAuth" = false; # Change to true on account login
        "identity.sync.useOAuthForSyncToken" = false; # Change to true on account login
        "identity.fxaccounts.account.device.name" = "${config.hostname}'s Firefox";

        # GPU
        "media.ffmpeg.vaapi.enabled" = true;
        "media.rdd-ffmpeg.enabled" = true;
        "media.av1.enabled" = true;
        "gfx.x11-egl.force-enabled" = true;

        # Other
        "extensions.autoDisableScopes" = 0;
        "media.navigator.video.enabled" = true;
        "media.navigator.audio.enabled" = true;
        "media.getusermedia.screensharing.enabled" = true;
        "media.getusermedia.audiocapture.enabled" = true;
        "browser.toolbars.bookmarks.visibility" = "always"; # newtab

        # Disable first-run stuff
        "extensions.screenshots.disabled" = true;
        "browser.newtabpage.activity-stream.floorp.newtab.releasenote.hide" = true;
        "browser.newtabpage.activity-stream.floorp.newtab.imagecredit.hide" = true;
        "browser.aboutConfig.showWarning" = false;
        "browser.disableResetPrompt" = true;
        "browser.download.panel.shown" = true;
        "browser.feeds.showFirstRunUI" = false;
        "browser.messaging-system.whatsNewPanel.enabled" = false;
        "browser.rights.3.shown" = true;
        "browser.shell.checkDefaultBrowser" = false;
        "browser.shell.defaultBrowserCheckCount" = 1;
        "browser.startup.homepage_override.mstone" = "ignore";
        "browser.uitour.enabled" = false;
        "startup.homepage_override_url" = "";
        "trailhead.firstrun.didSeeAboutWelcome" = true;
        "browser.bookmarks.restore_default_bookmarks" = false;
        "browser.bookmarks.addedImportButton" = true;
        "extensions.pocket.enabled" = false;

        # Don't ask for download dir
        "browser.download.useDownloadDir" = false;

        # Disable translate prompt
        "browser.translations.automaticallyPopup" = false;
        "browser.translations.neverTranslateLanguages" = "en";

        # Disable Newtab page
        "browser.contentblocking.category" = "standard"; # "strict"
        "browser.newtabpage.pinned" = "";
        "browser.topsites.contile.enabled" = false;
        "browser.newtabpage.activity-stream.enabled" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.topSitesRows" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.feeds.snippets" = false;
        "browser.newtabpage.activity-stream.feeds.discoverystreamfeed" = false;
        "browser.newtabpage.activity-stream.discoverystream.personalization.enabled" = false;
        "browser.newtabpage.activity-stream.discoverystream.saveToPocketCard.enabled" = false;
        "browser.newtabpage.activity-stream.discoverystream.sendToPocket.enabled" = false;
        "browser.newtabpage.activity-stream.discoverystream.spocTopsitesPlacement.enabled" = false;
        "browser.newtabpage.activity-stream.feeds.aboutpreferences" = false;
        "browser.newtabpage.activity-stream.feeds.recommendationprovider" = false;
        "browser.newtabpage.activity-stream.feeds.telemetry" = false;
        "browser.newtabpage.activity-stream.section.highlights.includePocket" = false;
        "browser.newtabpage.activity-stream.section.highlights.includeBookmarks" = false;
        "browser.newtabpage.activity-stream.section.highlights.includeDownloads" = false;
        "browser.newtabpage.activity-stream.section.highlights.includeVisited" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.system.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;

        # Disable Telemetry
        "browser.ping-centre.telemetry" = false;
        "datareporting.healthreport.service.enabled" = false;
        "datareporting.healthreport.uploadEnabled" = false;
        "datareporting.policy.dataSubmissionEnabled" = false;
        "datareporting.sessions.current.clean" = true;
        "devtools.onboarding.telemetry.logged" = false;
        "toolkit.telemetry.enabled" = false;
        "toolkit.telemetry.server" = "";
        "toolkit.telemetry.archive.enabled" = false;
        "toolkit.telemetry.bhrPing.enabled" = false;
        "toolkit.telemetry.firstShutdownPing.enabled" = false;
        "toolkit.telemetry.hybridContent.enabled" = false;
        "toolkit.telemetry.newProfilePing.enabled" = false;
        "toolkit.telemetry.prompted" = 2;
        "toolkit.telemetry.rejected" = true;
        "toolkit.telemetry.reportingpolicy.firstRun" = false;
        "toolkit.telemetry.shutdownPingSender.enabled" = false;
        "toolkit.telemetry.unified" = false;
        "toolkit.telemetry.unifiedIsOptIn" = false;
        "toolkit.telemetry.updatePing.enabled" = false;
        "toolkit.telemetry.coverage.opt-out" = true;
        "toolkit.coverage.opt-out" = true;
        "toolkit.coverage.endpoint.base" = "";
        "beacon.enabled" = false;

        # Disable studdies
        "app.shield.optoutstudies.enabled" = false;
        "app.normandy.enabled" = false;
        "app.normandy.api_url" = "";

        # Security settings
        "dom.security.https_only_mode" = true;
        "browser.region.network.url" = "";
        "browser.region.update.enabled" = false;
        "geo.provider.use_geoclue" = false;
        "privacy.trackingprotection.enabled" = true;
        "signon.autofillForms" = false;
        "network.auth.subresource-http-auth-allow" = 1;
        "media.peerconnection.enabled" = true; # WebRTC

        # Disable addons recommendation (uses Google Analytics)
        "extensions.getAddons.showPane" = false;
        "extensions.htmlaboutaddons.recommendations.enabled" = false;
        "browser.discovery.enabled" = false;

        # UI customization
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "browser.uiCustomization.state" = builtins.toJSON {
          placements = {
            widget-overflow-fixed-list = [ ];
            unified-extensions-area = [
              "sponsorblocker_ajay_app-browser-action"
              "_762f9885-5a13-4abd-9c77-433dcd38b8fd_-browser-action"
              "canvasblocker_kkapsner_de-browser-action"
              "jid1-ckhysaadh4nl6q_jetpack-browser-action"
              "_036a55b4-5e72-4d05-a06c-cba2dfcc134a_-browser-action"
              "_a6c4a591-f1b2-4f03-b3ff-767e5bedf4e7_-browser-action"
            ];
            nav-bar = [
              "back-button"
              "forward-button"
              "stop-reload-button"
              "customizableui-special-spring1"
              "home-button"
              "urlbar-container"
              "fxa-toolbar-menu-button"
              "privatebrowsing-button"
              "downloads-button"
              "customizableui-special-spring8"
              "customizableui-special-spring2"
              "save-to-pocket-button"
              "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action"
              "addon_darkreader_org-browser-action"
              "ublock0_raymondhill_net-browser-action"
              "jid1-mnnxcxisbpnsxq_jetpack-browser-action"
              "cookieautodelete_kennydo_com-browser-action"
              "unified-extensions-button"
            ];
            toolbar-menubar = [ "menubar-items" ];
            TabsToolbar = [
              "tabbrowser-tabs"
              "new-tab-button"
              "alltabs-button"
            ];
            PersonalToolbar = [ "personal-bookmarks" ];
            statusBar = [
              "screenshot-button"
              "fullscreen-button"
              "status-text"
            ];
          };
          seen = [
            "addon_darkreader_org-browser-action"
            "jid1-mnnxcxisbpnsxq_jetpack-browser-action"
            "ublock0_raymondhill_net-browser-action"
            "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action"
            "_762f9885-5a13-4abd-9c77-433dcd38b8fd_-browser-action"
            "sponsorblocker_ajay_app-browser-action"
            "developer-button"
            "cookieautodelete_kennydo_com-browser-action"
            "canvasblocker_kkapsner_de-browser-action"
            "jid1-ckhysaadh4nl6q_jetpack-browser-action"
            "_036a55b4-5e72-4d05-a06c-cba2dfcc134a_-browser-action"
            "_a6c4a591-f1b2-4f03-b3ff-767e5bedf4e7_-browser-action"
            "sidebar-reverse-position-toolbar"
            "undo-closed-tab"
            "profile-manager"
            "workspaces-toolbar-button"
          ];
          dirtyAreaCache = [
            "unified-extensions-area"
            "nav-bar"
            "toolbar-menubar"
            "TabsToolbar"
            "PersonalToolbar"
            "statusBar"
          ];
          currentVersion = 20;
          newElementCount = 8;
        };
      };
      userChrome = ''
        @namespace url("http://www.mozilla.org/keymaster/gatekeeper/there.is.only.xul");
        #ublock0_raymondhill_net-menuitem,
        #context-blockimage,
        #context-selectall + menuseparator + menuitem[label*="uBlock"],
        menuitem[label*="uBlock"],
        menuitem[label*="Bloquer"],
        #context-menu menuitem[oncommand*="ublock"],
        #context-inspect,
        #context-inspect-a11y,
        #context-viewsource,
        #context-viewinfo,
        #context-metadata,
        #context-keywordfield,
        #context-searchselect,
        #context-translate-selection,
        #context-translate-page,
        #context-viewpartialsource-selection,
        #context-viewpartialsource-mathml,
        #context-media-eme-learnmore,
        #context-media-eme-separator,
        #fill-login,
        #fill-login-separator,
        #context-pocket,
        #context-savelinktopocket,
        #context-sendpagetodevice,
        #context-sendlinktodevice,
        #context-sep-sendpagetodevice,
        #screenshots_mozilla_org-menuitem,
        #context-sep-screenshots_mozilla_org,
        #context-take-screenshot,
        #context-sep-selectall,
        #context-spell-check-enabled,
        #spell-check-separator,
        #context_sendTabToDevice,
        #context_moveTabOptions,
        #context_bookmarkTab,
        #context_bookmarkAllTabs,
        #context_selectAllTabs,
        #context_closeTabsToTheEnd,
        #context_closeOtherTabs,
        #context_undoCloseTab,
        #context-openlinkincontainertab,
        #context-openlinkincurrenttab,
        #context-containers-submenu,
        #context-sep-open,
        #context-bookmarklink,
        #context-searchselect-private,
        #context-sendimage,
        #context-emailimage,
        #context-sendlink,
        #context-emaillink,
        #context-openlinkinprivatecontainer,
        #context-openlinkinnewprivatewindow,
        #context-addpagetopanel,
        #context-addtowebpanel,
        #context-openasexternalbrowser,
        #context-openinexternalbrowser,
        #context-openpage-externalbrowser {display: none !important;}
        #contentAreaContextMenu menuseparator,
        #contentAreaContextMenu menuseparator:first-child,
        #contentAreaContextMenu menuseparator + menuseparator,
        #contentAreaContextMenu menuseparator:last-child {display: none !important;}
      '';
    };
  };

  xdg.mimeApps.defaultApplications = {
    "application/pdf" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
  };
}
