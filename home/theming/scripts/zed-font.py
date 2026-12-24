"""Set buffer_font_family in Zed's settings.json without disturbing its comments."""

import json
import re
import sys

path, family = sys.argv[1:]
with open(path) as file:
    text = file.read()
value = json.dumps(family)

# At the start of a line (or right after the brace), so commented-out ones don't count.
current = re.compile(r'(^\s*\{?\s*"buffer_font_family"\s*:\s*)(?:"(?:\\.|[^"\\])*"|null)', re.MULTILINE)
if current.search(text):
    new = current.sub(lambda m: m[1] + value, text, count=1)
else:
    # First key, so it never depends on another line's comma. The opening brace is
    # the first one outside a comment.
    brace = re.search(r"\A(?:\s|//[^\n]*\n|/\*.*?\*/)*\{", text, re.DOTALL)
    if not brace:
        sys.exit(f"{path} doesn't start with {{, so the font wasn't set")
    end = brace.end()
    new = f'{text[:end]}\n  "buffer_font_family": {value},{text[end:]}'

if new != text:
    with open(path, "w") as file:
        file.write(new)
