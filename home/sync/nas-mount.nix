# Login file for the NAS folders in /mnt/nas (desktop configuration.nix).
# Written once from the nas-backup-setup login; delete it to refresh after a password change.
{
  pkgs,
  lib,
  osConfig,
  ...
}:

let
  write = pkgs.writeShellScript "nas-credentials" ''
    set -euo pipefail
    PATH=${
      lib.makeBinPath [
        pkgs.rclone
        pkgs.gawk
        pkgs.coreutils
      ]
    }
    out="$HOME/.config/nas/credentials"
    [[ -s $out ]] && exit 0
    conf="$HOME/.config/rclone/rclone.conf"
    read_key() { awk -v k="$1" '/^\[/{s=($0=="[nas]")} s && $1==k {sub(/^[^=]*= */,""); print; exit}' "$conf" 2>/dev/null; }
    user="" pass=""
    if [[ -r $conf ]]; then
      user=$(read_key user)
      pass=$(read_key pass)
    fi
    if [[ -z $pass ]]; then
      echo "NAS folders: no NAS login yet; run nas-backup-setup, then apply again." >&2
      exit 0
    fi
    if ! plain=$(rclone reveal "$pass") || [[ -z $plain ]]; then
      echo "NAS folders: couldn't read the saved NAS password; run nas-backup-setup again." >&2
      exit 0
    fi
    mkdir -p "$(dirname "$out")"
    umask 077
    printf 'username=%s\npassword=%s\n' "''${user:-gavin}" "$plain" > "$out.tmp"
    mv "$out.tmp" "$out"
  '';
in
lib.mkIf osConfig.gav.features.sync.enable {
  home.activation.nasCredentials = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${write}
  '';
}
