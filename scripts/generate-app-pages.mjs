// Builds the public pages of each separate Waybi app (Road Code, Clover 识字, Waybi & Friends):
// a landing page at /<slug>/ plus /<slug>/privacy/ and /<slug>/support/.
// Sources live in apps/web/content/apps/<slug>/: app.json for the landing page and
// privacy.md / support.md copied from the app's own repository (its release/ folder).
// App Store Connect points each app's privacy, support and marketing URLs at these pages.
import { access, mkdir, readdir, readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const contentRoot = fileURLToPath(new URL('../apps/web/content/apps/', import.meta.url));
const publicRoot = fileURLToPath(new URL('../apps/web/public/', import.meta.url));
const email = 'support@waybi.co';
const site = 'https://waybi.co';

const esc = (value) => String(value).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;').replaceAll("'", '&#39;');
const hasCjk = (text) => /[\u3400-\u9fff]/.test(text);

// GitHub-style heading anchors, so links such as "#clover-识字-隐私政策" in the source work.
const anchor = (text) => text.toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').trim().replace(/\s+/g, '-');

// Inline markdown: `code`, **bold**, *italic*, [text](url) and bare support@waybi.co.
function inline(text) {
  return esc(text)
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    .replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, label, href) => `<a href="${href}">${label}</a>`)
    .replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>')
    .replace(/(^|[^*])\*([^*]+?)\*/g, '$1<em>$2</em>')
    .replace(/(^|[\s(>])support@waybi\.co(?![^<]*<\/a>)/g, `$1<a href="mailto:${email}">${email}</a>`);
}

// A "| a | b |" table: the first row is the header, the second the "| --- |" divider.
const cells = (row) => row.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map((cell) => cell.trim());
function renderTable(rows) {
  const [header, , ...body] = rows.map(cells);
  const head = `<thead><tr>${header.map((cell) => `<th scope="col">${inline(cell)}</th>`).join('')}</tr></thead>`;
  const rest = body.map((row) => `<tr>${row.map((cell) => `<td>${inline(cell)}</td>`).join('')}</tr>`).join('');
  return `<div class="table-wrap"><table>${head}<tbody>${rest}</tbody></table></div>`;
}

// Block markdown for the policy files: headings, paragraphs (lines kept with <br>),
// "- " lists, "|" tables and "---" between the English and Chinese halves. The first
// part's "#" heading is the page H1; a later part's headings drop one level and the
// part is marked lang="zh-Hans" when its heading is Chinese, so "#<heading>" anchors work.
function renderMarkdown(markdown) {
  const parts = markdown.replace(/\r\n/g, '\n').split(/\n---\n/);
  let h1 = '';
  const html = parts.map((part, index) => {
    const out = [];
    let paragraph = [];
    let list = [];
    let table = [];
    const flush = () => {
      if (paragraph.length) out.push(`<p>${paragraph.map(inline).join('<br>')}</p>`);
      if (list.length) out.push(`<ul>${list.map((item) => `<li>${inline(item)}</li>`).join('')}</ul>`);
      if (table.length) {
        if (table.length < 2 || !/^\|?\s*:?-{3,}/.test(table[1])) throw new Error(`Table without a "| --- |" divider: ${table[0]}`);
        out.push(renderTable(table));
      }
      paragraph = [];
      list = [];
      table = [];
    };
    for (const line of part.split('\n')) {
      const heading = line.match(/^(#{1,3})\s+(.*)$/);
      if (/^\|/.test(line)) {
        if (paragraph.length || list.length) flush();
        table.push(line);
      } else if (heading) {
        flush();
        const level = heading[1].length + (index > 0 ? 1 : 0);
        const text = heading[2].trim();
        if (level === 1) {
          h1 = text;
          continue;
        }
        out.push(`<h${level} id="${esc(anchor(text))}">${inline(text)}</h${level}>`);
      } else if (/^-\s+/.test(line)) {
        if (paragraph.length || table.length) flush();
        list.push(line.replace(/^-\s+/, ''));
      } else if (!line.trim()) {
        flush();
      } else {
        if (list.length || table.length) flush();
        paragraph.push(line.trim());
      }
    }
    flush();
    const body = out.join('');
    if (index === 0) return body;
    const firstHeading = part.match(/^#{1,3}\s+(.*)$/m)?.[1] ?? '';
    return `<hr><div${hasCjk(firstHeading) ? ' lang="zh-Hans"' : ''}>${body}</div>`;
  }).join('');
  return { h1, html };
}

function shell({ app, kind, title, description, canonical, body, head = '' }) {
  const links = [
    ['', app.name],
    ['privacy/', 'Privacy policy'],
    ['support/', 'Support'],
  ];
  const nav = links.map(([suffix, label]) => {
    const current = (suffix === '' && kind === 'landing') || suffix === `${kind}/`;
    return `<a href="/${app.slug}/${suffix}"${current ? ' aria-current="page"' : ''}>${esc(label)}</a>`;
  }).join('');
  return `<!doctype html>
<html lang="en-NZ"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>${esc(title)}</title><meta name="description" content="${esc(description)}"><link rel="canonical" href="${canonical}"><link rel="stylesheet" href="/service-pages.css"><link rel="stylesheet" href="/app-pages.css"><link rel="icon" href="/favicon.svg">${head}</head>
<body><a class="skip" href="#main">Skip to content</a><header><a class="brand" href="/"><img src="/brand/waybi-lockup.svg" alt="Waybi" width="155" height="40"></a><nav aria-label="${esc(app.name)}">${nav}</nav></header>
<main id="main">${body}</main><footer><a href="/">Waybi</a><span>Support and privacy contact: <a href="mailto:${email}">${email}</a></span></footer></body></html>
`;
}

function landingPage(app) {
  const page = app.landing;
  const canonical = `${site}/${app.slug}/`;
  const storeUrl = `https://apps.apple.com/nz/app/id${app.appStoreId}`;
  const availability = app.appStoreLive
    ? `<a class="contact" href="${storeUrl}">${esc(page.availabilityLive)} <span aria-hidden="true">↗</span></a>`
    : `<p class="availability">${esc(page.availability)}</p>`;
  const shots = `<div class="shots">${page.shots.map((shot) => `<img src="${shot.src}" alt="${esc(shot.alt)}" width="440" height="956" loading="lazy">`).join('')}</div>`;
  const sections = (list) => list.map(([title, text]) => `<section><h2>${inline(title)}</h2><p>${inline(text)}</p></section>`).join('');
  const zh = page.zh;
  const structured = {
    '@context': 'https://schema.org',
    '@type': 'MobileApplication',
    name: app.appStoreName,
    operatingSystem: 'iOS',
    applicationCategory: app.category,
    url: canonical,
    description: page.description,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'NZD' },
    publisher: { '@type': 'Organization', name: 'Waybi', url: `${site}/` },
  };
  const body = `<p class="eyebrow">${esc(page.eyebrow)}</p><h1>${inline(page.h1)}</h1><p class="intro">${inline(page.intro)}</p>${availability}${shots}${sections(page.sections)}<p class="note">${inline(page.note)}</p><hr><div lang="zh-Hans"><h2>${inline(zh.h2)}</h2><p class="intro">${inline(zh.intro)}</p>${sections(zh.sections)}<p class="note">${inline(zh.note)}</p></div><p class="links"><a href="/${app.slug}/support/">Support · 支持</a> · <a href="/${app.slug}/privacy/">Privacy policy · 隐私政策</a></p>`;
  return shell({
    app,
    kind: 'landing',
    title: page.title,
    description: page.description,
    canonical,
    body,
    head: `<meta property="og:type" content="website"><meta property="og:title" content="${esc(page.title)}"><meta property="og:description" content="${esc(page.description)}"><meta property="og:url" content="${canonical}"><meta property="og:image" content="${site}${page.shots[0].src}"><script type="application/ld+json">${JSON.stringify(structured)}</script>`,
  });
}

// A page rendered from <kind>.md. Extra pages (app.pages) can list files that sit next
// to the page in apps/web/public/<slug>/<kind>/, such as licence texts; they are linked
// at the end of the page and must exist.
async function policyPage(app, kind, meta = app[kind]) {
  const markdown = await readFile(path.join(contentRoot, app.slug, `${kind}.md`), 'utf8');
  const { h1, html } = renderMarkdown(markdown);
  const canonical = `${site}/${app.slug}/${kind}/`;
  const eyebrow = meta.eyebrow || (kind === 'privacy' ? 'PRIVACY' : 'HELP');
  let files = '';
  if (meta.files?.length) {
    for (const file of meta.files) await access(path.join(publicRoot, app.slug, kind, file));
    files = `<h2 id="files">Files · 文件</h2><ul>${meta.files.map((file) => `<li><a href="/${app.slug}/${kind}/${file}"><code>${esc(file)}</code></a></li>`).join('')}</ul>`;
  }
  const body = `<p class="eyebrow">${esc(app.name.toUpperCase())} · ${esc(eyebrow)}</p><h1>${inline(h1)}</h1><a class="contact" href="mailto:${email}">${email} <span aria-hidden="true">↗</span></a>${html}${files}<p class="updated">Last updated: <time datetime="${app.updated}">${app.updated}</time></p>`;
  return shell({ app, kind, title: meta.title, description: meta.description, canonical, body });
}

const generated = [];
for (const entry of await readdir(contentRoot, { withFileTypes: true })) {
  if (!entry.isDirectory()) continue;
  const app = JSON.parse(await readFile(path.join(contentRoot, entry.name, 'app.json'), 'utf8'));
  if (app.slug !== entry.name) throw new Error(`${entry.name}/app.json has slug ${app.slug}`);
  const pages = [
    ['', landingPage(app)],
    ['privacy/', await policyPage(app, 'privacy')],
    ['support/', await policyPage(app, 'support')],
  ];
  for (const [kind, meta] of Object.entries(app.pages || {})) pages.push([`${kind}/`, await policyPage(app, kind, meta)]);
  for (const [suffix, html] of pages) {
    const directory = path.join(publicRoot, app.slug, suffix);
    await mkdir(directory, { recursive: true });
    await writeFile(path.join(directory, 'index.html'), html);
    generated.push(`/${app.slug}/${suffix}`);
  }
}
console.log(`Generated app pages: ${generated.join(', ')}`);
