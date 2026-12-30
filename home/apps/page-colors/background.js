// Copies the theme colors Pywalfox sets into storage, where the page scripts read them.
const css = (c) => (Array.isArray(c) ? `rgb(${c.join(",")})` : c);

async function sync(info) {
  const theme = info && info.theme ? info.theme : await browser.theme.getCurrent();
  const c = (theme && theme.colors) || {};
  if (!c.frame) return;
  // Same roles and mixes as zen-live.css.
  const bg = css(c.frame);
  const text = css(c.toolbar_field_text || c.toolbar_text);
  const lift = (pct) => (text ? `color-mix(in srgb, ${text} ${pct}%, ${bg})` : bg);
  const colors = {
    bg,
    bgLight: lift(8),
    bgExtra: lift(15),
    text,
    accent: css(c.tab_loading || c.icons_attention),
    accent2: css(c.icons_attention || c.tab_loading),
  };
  await browser.storage.local.set({ colors });
}

browser.theme.onUpdated.addListener(sync);
sync();
