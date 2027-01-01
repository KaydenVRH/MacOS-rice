// The page style (../glasstty.user.css) paints with --gt-* names. This fills them in from
// glasstty's palette file, which `palette` links to: an unpacked extension is read from disk
// each time, so a new theme shows without a reload. Only the page in front looks at the file;
// the others hear about it through storage.
const style = document.createElement('style');
style.id = 'glasstty-colours';
let last = '';

const rgb = c => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
const mix = (a, b, t) => '#' + rgb(a).map((v, i) => Math.round(v * (1 - t) + rgb(b)[i] * t).toString(16).padStart(2, '0')).join('');

function css(palette) {
  const p = {};
  for (const line of palette.split('\n')) { const [k, v] = line.split(' '); if (/^#[0-9a-f]{6}$/i.test(v)) p[k] = v; }
  if (!p.background || !p.foreground || !p.color15) return '';
  const [r, g, b] = rgb(p.background), light = r * .3 + g * .59 + b * .11 > 128, n = light ? 0 : 8; // light ground: the darker eight
  const v = {
    scheme: light ? 'light' : 'dark', dark: light ? 0 : 1, bg: p.background, fg: p.foreground, accent: p.accent, ink: p['accent-text'], notice: p.notice,
    bar: p.bar, 'bar-fg': p['bar-text'], raised: p.raised, muted: mix(p.muted, p.foreground, .45), line: p.border,
    red: p['color' + (1 + n)], green: p['color' + (2 + n)], yellow: p['color' + (3 + n)], blue: p['color' + (4 + n)], cyan: p['color' + (6 + n)],
  };
  return ':root{' + Object.entries(v).map(([k, c]) => `--gt-${k}:${c}!important`).join(';') + '}';
}
function wear(palette) {
  if (palette && palette !== last) { last = palette; style.textContent = css(palette); }
  if (!style.isConnected) document.documentElement?.append(style);
}
async function look() {
  if (document.hidden) return;
  try {
    const now = await (await fetch(chrome.runtime.getURL('palette'), { cache: 'no-store' })).text();
    if (now !== last) { wear(now); chrome.storage.local.set({ palette: now }); } else wear();
  } catch { if (!chrome.runtime?.id) clearInterval(timer); } // the extension was reloaded or removed
}

chrome.storage.local.get('palette').then(s => wear(s.palette));
chrome.storage.onChanged.addListener(c => wear(c.palette?.newValue));
let timer;
if (window === top) {
  look();
  timer = setInterval(look, 2000);
  document.addEventListener('visibilitychange', look);
}
