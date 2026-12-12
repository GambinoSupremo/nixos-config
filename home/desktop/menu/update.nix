[
  {
    id = "update";
    title = "Update";
    glyph = "package";
    sub = "apply, update, last changes";
  }
  {
    id = "update.apply";
    title = "Apply config";
    glyph = "wand";
    run = "term apply";
  }
  {
    id = "update.inputs";
    title = "Update inputs";
    glyph = "cloud-download";
    run = "term update";
  }
  {
    id = "update.changes";
    title = "Last changes";
    glyph = "list-details";
    sub = "What changed on the last apply/update";
    run = "term 'cat ~/.cache/nixos-sync/last-changes.txt 2>/dev/null; or echo No saved changes yet.'";
  }
]
