{ pkgs, ... }:

{
  home.packages = [ pkgs.thunderbird ];

  xdg.mimeApps.defaultApplications = {
    "x-scheme-handler/mailto" = "thunderbird.desktop";
    "message/rfc822" = "thunderbird.desktop";
  };
}
