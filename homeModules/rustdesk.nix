{ pkgs, lib, ... }:

# RustDesk client pointed at the self-hosted server (stack "rustdesk" in Komodo, docker-1).
# RustDesk rewrites RustDesk2.toml itself, so the server options are merged at activation instead of
# managing the file (a read-only symlink would break the app).
let
  server = "rustdesk.7mairot.com";
  key = "z6OTe8BBRb2ZfLhjtl+hcJD21D3HsCwFJF1EJhYRYQw=";
in
{
  home.packages = [ pkgs.rustdesk-flutter ];

  home.activation.rustdeskServer = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.config/rustdesk/RustDesk2.toml"
    mkdir -p "$(dirname "$f")"
    [ -f "$f" ] || touch "$f"
    if ! grep -q "^custom-rendezvous-server = '${server}'" "$f"; then
      ${pkgs.gnused}/bin/sed -i -E "/^(custom-rendezvous-server|relay-server|key) = /d" "$f"
      grep -q '^\[options\]' "$f" || printf '\n[options]\n' >> "$f"
      ${pkgs.gnused}/bin/sed -i "/^\[options\]/a custom-rendezvous-server = '${server}'\nrelay-server = '${server}'\nkey = '${key}'" "$f"
    fi
  '';
}
