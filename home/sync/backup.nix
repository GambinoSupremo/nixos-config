# Nightly encrypted copy of the NAS "personal" share to pCloud (desktop only).
# rclone remotes live in ~/.config/rclone/rclone.conf; nas-backup-setup makes them once.
{
  pkgs,
  lib,
  osConfig,
  ...
}:

let
  # Sign in to the NAS and pCloud, and generate the encryption password (goes in Keeper).
  setup = pkgs.writeShellApplication {
    name = "nas-backup-setup";
    runtimeInputs = [
      pkgs.rclone
      pkgs.openssl
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      remotes=$(rclone listremotes)
      new_login=""

      if [[ $remotes != *nas:* ]]; then
        echo "NAS login (the account you use for the Personal share)."
        read -rp "Username [gavin]: " user
        read -rsp "Password: " pass
        echo
        rclone config create nas smb host=10.0.0.117 user="''${user:-gavin}" pass="$pass" --obscure >/dev/null
        new_login=1
      fi
      if ! rclone lsf --max-depth 1 nas:personal >/dev/null; then
        if [[ -n $new_login ]]; then
          rclone config delete nas
          echo "Couldn't open the NAS Personal share with that login. Run nas-backup-setup again."
        else
          echo "Couldn't open the NAS Personal share. Check the NAS is on; your saved login was kept."
          echo "If the password changed, run: rclone config delete nas, then nas-backup-setup."
        fi
        exit 1
      fi
      echo "✓ NAS works"

      if [[ $remotes != *pcloud:* ]]; then
        echo "A browser window will open. Sign in to pCloud and click Allow."
        rclone config create pcloud pcloud >/dev/null
      fi
      rclone about pcloud: >/dev/null
      echo "✓ pCloud works"

      if [[ $remotes != *pcloud-crypt:* ]]; then
        pw=$(openssl rand -hex 16)
        echo
        echo "Backup encryption password:  $pw"
        echo "Save it in Keeper now (e.g. \"pCloud NAS backup\"). Without it the backup can't be opened."
        read -rp "Type saved once it's in Keeper: " ok
        if [[ $ok != saved ]]; then
          echo "Stopped. Nothing was created; run nas-backup-setup again."
          exit 1
        fi
        rclone config create pcloud-crypt crypt remote=pcloud:Gavin/NAS-Backup password="$pw" --obscure >/dev/null
      fi
      echo "✓ Encryption set up"

      systemctl --user start --no-block nas-backup.service
      echo "First backup started in the background. You'll get a notification if it fails."
    '';
  };

  # Changed or deleted files go to changed/<date> instead of vanishing; kept 90 days.
  backup = pkgs.writeShellScript "nas-backup" ''
    set -euo pipefail
    PATH=${
      lib.makeBinPath [
        pkgs.rclone
        pkgs.coreutils
        pkgs.alerts
        pkgs.curl
      ]
    }
    # healthchecks.io ping URL, kept outside the repo (mode 600); no file, no ping.
    hc_url_file="$HOME/.config/nas-backup/healthchecks-url"
    hc_ping() { if [[ -r $hc_url_file ]]; then curl -fsS -m 10 --retry 3 -o /dev/null "$(cat "$hc_url_file")$1" || true; fi; }
    fail() { notify-send -a "NAS backup" -u critical "NAS backup failed" "$1 (journalctl --user -u nas-backup)"; hc_ping /fail; exit 1; }

    if [[ $(rclone listremotes) != *pcloud-crypt:* ]]; then
      echo "Not set up yet; run nas-backup-setup."
      fail "Not set up yet; run nas-backup-setup"
    fi
    # After an outage or a login before Wi-Fi is up: retry every 10 minutes for 6 hours.
    wait_for() {
      local name=$1 tries=36
      shift
      until rclone "$@" --retries 1 --low-level-retries 1 --contimeout 10s >/dev/null; do
        tries=$((tries - 1))
        if ((tries == 0)); then fail "Couldn't reach $name for 6 hours"; fi
        echo "Can't reach $name yet; trying again in 10 minutes."
        sleep 600
      done
    }
    wait_for "the NAS" lsf --max-depth 1 nas:personal
    wait_for pCloud about pcloud:

    # Optional hook from other modules: copies extra local files into the share first.
    pre_sync="$HOME/.config/nas-backup/pre-sync"
    if [[ -x $pre_sync ]]; then "$pre_sync" || fail "The pre-sync step didn't finish"; fi

    rclone sync nas:personal pcloud-crypt:current \
      --backup-dir "pcloud-crypt:changed/$(date +%F)" \
      --max-delete 1000 -v || fail "Copying to pCloud didn't finish"

    cutoff=$(date -d '90 days ago' +%F)
    # changed/ doesn't exist until something has changed.
    { rclone lsf --dirs-only pcloud-crypt:changed 2>/dev/null || true; } | while read -r d; do
      if [[ ''${d%/} < $cutoff ]]; then rclone purge "pcloud-crypt:changed/''${d%/}"; fi
    done
    hc_ping ""
  '';

  # One alert per dry spell: the last success it was sent for is remembered.
  age-check = pkgs.writeShellApplication {
    name = "nas-backup-age";
    runtimeInputs = [
      pkgs.alerts
      pkgs.coreutils
      pkgs.jq
      pkgs.systemd
    ];
    text = builtins.readFile ./backup-age.sh;
  };
in
lib.mkIf osConfig.gav.features.sync.enable {
  home.packages = [ setup ];

  systemd.user.services.nas-backup = {
    Unit.Description = "Encrypted backup of the NAS Personal share to pCloud";
    Service = {
      Type = "oneshot";
      ExecStart = toString backup;
      Nice = 10;
      IOSchedulingClass = "idle";
    };
  };

  systemd.user.services.nas-backup-age = {
    Unit.Description = "Warn when the last good NAS backup is over three days old";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe age-check;
    };
  };
  systemd.user.timers.nas-backup-age = {
    Unit.Description = "Check the age of the last NAS backup";
    Timer = {
      OnStartupSec = "10m";
      OnUnitActiveSec = "6h";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # Persistent: if the PC was off at midnight, it runs soon after the next login.
  systemd.user.timers.nas-backup = {
    Unit.Description = "Nightly NAS to pCloud backup";
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "15m";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
