# `remind` / `r`: one line, e.g. "call the bank tomorrow", becomes a Lunatask task
# in Personal (token in ~/.config/lunatask/token).
{ pkgs, lib, ... }:

let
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
in
{
  home.packages = [
    remind
    r
  ];
}
