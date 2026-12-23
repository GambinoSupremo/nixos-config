{ pkgs, ... }:
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "quick-thought";
      runtimeInputs = with pkgs; [
        zenity
        jq
        xdg-utils
        alerts
        coreutils
      ];
      text = ''
        entry=$(zenity --entry --title="Quick thought" --width=440 \
          --text="What’s on your mind? Start with * for a moment to remember." \
          --ok-label="Save") || exit 0
        content=$(printf '%s' "$entry" | jq -Rrs --arg time "$(date +%H:%M)" '
          gsub("\\s+"; " ") | sub("^ "; "") | sub(" $"; "")
          | (if startswith("*") then "#moment" else "#thought" end) as $tag
          | sub("^\\* ?"; "") | select(length > 0)
          | "\n\n\($time) \($tag) \(.)\n" | @uri')
        [ -n "$content" ] || exit 0
        if ! xdg-open "obsidian://daily?vault=Personal&append=true&heading=Thoughts&silent=true&content=$content"; then
          notify-send -a "Quick thought" "Quick thought" "Could not send your entry to Obsidian."
          exit 1
        fi
      '';
    })
  ];
}
