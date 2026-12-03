# `remind` / `r`: one line, e.g. "call the bank tomorrow", becomes a Lunatask task
# in Personal (token in ~/.config/lunatask/token). A once-a-minute check still pops
# up timed Todoist tasks when due, with Done/Snooze (token in ~/.config/todoist/token).
{ pkgs, lib, ... }:

let
  api = "https://api.todoist.com/api/v1";

  # Shared by all three scripts. seen: "<task>@<due> never|<snooze-until>".
  common = ''
    token_file=''${XDG_CONFIG_HOME:-$HOME/.config}/todoist/token
    state_dir=''${XDG_STATE_HOME:-$HOME/.local/state}/reminders
    seen=$state_dir/seen
    token() { tr -d '[:space:]' <"$token_file"; }
    set_seen() {
      mkdir -p "$state_dir"
      (
        flock 9
        touch "$seen"
        awk -v k="$1" '$1 != k' "$seen" >"$seen.tmp"
        echo "$1 $2" >>"$seen.tmp"
        mv "$seen.tmp" "$seen"
      ) 9>"$seen.lock"
    }
  '';

  deps = [
    pkgs.curl
    pkgs.jq
    pkgs.libnotify
    pkgs.util-linux # flock
    pkgs.gawk
  ];

  # Lunatask's API doesn't read dates from the name, so a trailing day phrase is
  # cut off here and sent as the date. Times are dropped (Lunatask is date-only).
  remind = pkgs.writeShellApplication {
    name = "remind";
    runtimeInputs = [
      pkgs.curl
      pkgs.jq
      pkgs.libnotify
      pkgs.zenity
    ];
    text = ''
      token_file=''${XDG_CONFIG_HOME:-$HOME/.config}/lunatask/token
      area=f8d354fe-0813-493a-8735-872ca160f0a2 # Personal
      [ -r "$token_file" ] || { notify-send -a Tasks "No Lunatask token" "Put it in $token_file"; exit 1; }
      text=''${*:-$(zenity --entry --title="New task" --text="What and when? (e.g. call the bank tomorrow)" --width=420)} || exit 0
      [ -n "''${text// /}" ] || exit 0

      shopt -s nocasematch
      name=$text phrase=
      time_re='^(.*[^ ]) +[0-9]{1,2}(:[0-9]{2})? ?(am|pm)$'
      if [[ $name =~ $time_re ]]; then name=''${BASH_REMATCH[1]}; phrase=today; fi
      [[ $name =~ ^(.*[^ ])\ +at$ ]] && name=''${BASH_REMATCH[1]}
      d='(mon|tues|wednes|thurs|fri|satur|sun)day'
      m='(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*'
      o='(st|nd|rd|th)?'
      date_re="^(.*[^ ]) +(today|tonight|tomorrow|((next|this) )?$d|$m [0-9]{1,2}$o|[0-9]{1,2}$o $m|in [0-9]+ (days?|weeks?|months?)|[0-9]{4}-[0-9]{2}-[0-9]{2})$"
      if [[ $name =~ $date_re ]]; then name=''${BASH_REMATCH[1]}; phrase=''${BASH_REMATCH[2]}; fi
      if [ -n "$phrase" ]; then
        while [[ $name =~ ^(.*[^ ])\ +(on|by|next|this)$ ]]; do name=''${BASH_REMATCH[1]}; done
      fi
      shopt -u nocasematch

      on=
      if [ -n "$phrase" ]; then
        p=$(sed -E 's/^(this|in) //I; s/tonight/today/I; s/([0-9])(st|nd|rd|th)/\1/I' <<<"$phrase")
        on=$(date -d "$p" +%F)
        [[ $on < $(date +%F) ]] && on=$(date -d "$on +1 year" +%F)
      fi

      body=$(jq -n --arg n "$name" --arg a "$area" --arg o "$on" \
        '{name: $n, area_id: $a} + (if $o == "" then {} else {scheduled_on: $o} end)')
      if curl -sSf -X POST https://api.lunatask.app/v1/tasks \
        -H "Authorization: bearer $(tr -d '[:space:]' <"$token_file")" \
        -H 'Content-Type: application/json' -d "$body" >/dev/null; then
        if [ -n "$on" ]; then when=$(date -d "$on" '+%a %b %-d'); else when="No date"; fi
        notify-send -a Tasks "$name" "Added to Lunatask · $when"
      else
        notify-send -a Tasks "Couldn't add it" "$text"
      fi
    '';
  };

  r = pkgs.writeShellScriptBin "r" ''exec ${lib.getExe remind} "$@"'';

  # One pop-up; waits for a click.
  popup = pkgs.writeShellApplication {
    name = "reminder-popup";
    runtimeInputs = deps;
    text = common + ''
      id=$1 key=$2 title=$3 body=$4
      action=$(notify-send -a Reminders -u critical -i appointment-soon \
        --action=done=Done --action=snooze="Snooze 10 min" --wait "$title" "$body" || true)
      case $action in
        done)
          if curl -sSf -X POST "${api}/tasks/$id/close" -H "Authorization: Bearer $(token)" >/dev/null; then
            notify-send -a Reminders -t 3000 "Done" "$title"
          else
            notify-send -a Reminders "Couldn't tick it off" "$title"
          fi
          ;;
        snooze) set_seen "$key" "$(($(date +%s) + 600))" ;;
      esac
    '';
  };

  # Finds timed tasks that are due and not shown yet; pops each up in its own unit.
  # Times are checked here: the API's today/overdue filters return nothing.
  check = pkgs.writeShellApplication {
    name = "reminders-check";
    runtimeInputs = deps ++ [ pkgs.systemd ];
    text = common + ''
      mkdir -p "$state_dir"
      touch "$seen"
      fails=$state_dir/fails
      if ! [ -r "$token_file" ] || ! tasks=$(curl -sSf -G --max-time 20 ${api}/tasks/filter \
        -H "Authorization: Bearer $(token)" \
        --data-urlencode 'query=!no time' --data-urlencode limit=200); then
        n=$(($(cat "$fails" 2>/dev/null || echo 0) + 1))
        echo "$n" >"$fails"
        if [ "$n" -eq 5 ]; then
          notify-send -a Reminders "Reminders can't reach Todoist" \
            "PC pop-ups are paused until it's back. Phone alerts still work."
        fi
        exit 0
      fi
      rm -f "$fails"

      now=$(date +%s)
      keys=()
      while IFS=$'\t' read -r id due content; do
        at=$(date -d "$due" +%s)
        key="$id@$due"
        keys+=("$key")
        ((at <= now)) || continue
        next=$(awk -v k="$key" '$1 == k { print $2 }' "$seen")
        if [ "$next" = never ] || { [ -n "$next" ] && ((next > now)); }; then continue; fi
        if [ "$(date -d "@$at" +%F)" = "$(date +%F)" ]; then when="Due $(date -d "@$at" '+%-I:%M %p')"
        else when="Due $(date -d "@$at" '+%a %-I:%M %p')"; fi
        set_seen "$key" never
        systemd-run --user --collect --quiet ${lib.getExe popup} "$id" "$key" "$content" "$when"
      done < <(jq -r '.results[] | select(.due.date // "" | contains("T")) | [.id, .due.date, .content] | @tsv' <<<"$tasks")

      # Forget reminders that are done or moved.
      (
        flock 9
        printf '%s\n' "''${keys[@]}" >"$state_dir/current"
        awk 'NR == FNR { k[$1]; next } $1 in k' "$state_dir/current" "$seen" >"$seen.tmp"
        mv "$seen.tmp" "$seen"
      ) 9>"$seen.lock"
    '';
  };
in
{
  home.packages = [
    remind
    r
  ];

  systemd.user.services.reminders-check = {
    Unit.Description = "Pop up due Todoist reminders";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe check;
    };
  };
  systemd.user.timers.reminders-check = {
    Unit = {
      Description = "Check Todoist reminders every minute";
      PartOf = [ "graphical-session.target" ];
    };
    Timer = {
      OnCalendar = "*:*:00";
      AccuracySec = "1s";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
