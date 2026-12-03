# Ladybird: the same search and privacy choices as Zen (zen.nix).
# Ladybird rewrites Settings.json itself, so apply merges these keys in.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  forced = {
    firstRunComplete = true;

    # Kagi with suggestions, like Zen.
    searchEngine = {
      engine = "Kagi";
      suggestions = true;
    };

    # Leave DNS to Mullvad, like Zen.
    dnsSettings.mode = "system";

    # Privacy: GPC on; these lists match uBlock Origin's defaults in Zen (ads, trackers, cookie banners, annoyances).
    globalPrivacyControl = true;
    contentBlockers = {
      enabled = true;
      builtInLists = {
        easyList = true;
        easyPrivacy = true;
        easyListCookie = true;
        fanboyAnnoyances = true;
        fanboySocial = true;
      };
    };
    backgroundNetworking = {
      enabled = true;
      features.contentBlockerSubscriptionUpdates = true;
    };

    # Zen's look: bookmarks bar, tabs down the left, colors from the theme.
    appearance = {
      showBookmarksBar = "always";
      interfaceTheme = "system";
      websiteColorScheme = "system";
    };
    # Collapsed sidebar that opens on hover, like Zen's.
    tabs = {
      verticalTabsEnabled = true;
      verticalTabsPosition = "left";
      verticalTabsExpanded = false;
      verticalTabsExpandOnHover = true;
    };
  };
in
{
  home.activation.ladybirdSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="${config.xdg.configHome}/Ladybird/Profiles/default/Settings.json"
    run mkdir -p "$(dirname "$f")"
    tmp="$(mktemp)"
    if { [ -s "$f" ] && cat "$f" || echo '{}'; } \
        | ${lib.getExe pkgs.jq} --argjson forced ${lib.escapeShellArg (builtins.toJSON forced)} \
        '. * $forced' > "$tmp"; then
      run mv "$tmp" "$f"
    else
      rm -f "$tmp"
      echo "ladybird: Settings.json is not valid JSON, left alone" >&2
    fi
  '';
}
