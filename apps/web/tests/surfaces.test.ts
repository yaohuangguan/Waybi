import { expect, it, vi } from 'vitest';
import { readFileSync } from 'node:fs';

it('dashboard remains usable as a guest and loads a saved profile', async () => {
  vi.stubGlobal('fetch',vi.fn().mockResolvedValue(Response.json({user:{id:'u',email:'driver@example.test'},language:'zh',voiceEnabled:false,recentDestinations:[],savedPlaces:[],routeHistory:[],reviews:[]})));
  await import('../src/dashboard');
  await vi.waitFor(()=>expect(document.querySelector('#dashboardStatusText')?.textContent).toBe('已同步'));
  expect(document.documentElement.lang).toBe('zh-CN');
  expect(document.querySelector<HTMLElement>('#dashboardContent')?.hidden).toBe(false);
  expect(document.body.textContent).toContain('driver@example.test');
});
it('marketing localizes, closes its accessible menu, and rejects an unsafe store link', async () => {
  vi.stubEnv('VITE_APP_STORE_URL','https://apps.apple.com.evil.test/id123');
  await import('../src/marketing');
  expect(document.querySelector('a.store-button')).toBeNull();
  expect(document.querySelector<HTMLButtonElement>('.store-button')?.disabled).toBe(true);
  document.querySelector<HTMLButtonElement>('.menu')!.click();
  expect(document.querySelector('.menu')?.getAttribute('aria-expanded')).toBe('true');
  document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}));
  expect(document.querySelector('.menu')?.getAttribute('aria-expanded')).toBe('false');
  document.querySelector<HTMLButtonElement>('.language')!.click();
  expect(localStorage.getItem('waybi-language')).toBe('zh');
  expect(document.documentElement.lang).toBe('zh-CN');
});
it('marketing allows an official store listing and closes the menu on navigation', async () => {
  vi.stubEnv('VITE_APP_STORE_URL','https://apps.apple.com/nz/app/waybi/id123456');
  await import('../src/marketing');
  expect(document.querySelector<HTMLAnchorElement>('a.store-button')?.href).toContain('apps.apple.com/');
  expect(document.querySelector<HTMLAnchorElement>('.hero-actions a.button')?.href).toBe('https://apps.apple.com/nz/app/waybi/id123456');
  expect(document.querySelector('.hero-note')).toBeNull();
  expect(document.querySelector<HTMLButtonElement>('.friends-store-button')?.disabled).toBe(true);
  document.querySelector<HTMLButtonElement>('.menu')!.click();
  document.querySelector<HTMLAnchorElement>('.nav a')!.click();
  expect(document.querySelector('.menu')?.getAttribute('aria-expanded')).toBe('false');
});
it('marketing leads with camera navigation and puts both app downloads right after the hero', async () => {
  vi.stubEnv('VITE_FRIENDS_APP_STORE_URL','https://apps.apple.com/nz/app/waybi-friends/id654321');
  await import('../src/marketing');
  expect(document.title).toContain('Camera');
  const hero=document.querySelector('main > section.hero')!;
  expect([...hero.children].map(child=>child.id||child.className)).toEqual(['hero-copy','download','preview']);
  expect([...document.querySelectorAll('main > section')].map(section=>section.id||section.className).slice(0,2)).toEqual(['hero','awareness']);
  expect(document.querySelectorAll('#download .app-card')).toHaveLength(2);
  expect(document.querySelector<HTMLAnchorElement>('a.friends-store-button')?.href).toContain('/id654321');
  expect(document.querySelector('.hero-actions a.button')?.getAttribute('href')).toBe('#download');
});
it('marketing shows the Plus launch price only while the store listing is live and the window is open', async () => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(new Date('2027-01-10T00:00:00Z'));
  vi.stubEnv('VITE_PLUS_LAUNCH_PRICE_UNTIL','2027-01-20');
  await import('../src/marketing');
  expect(document.querySelector('.launch-badge')).toBeNull();
  expect(document.querySelector('.promise-strip')?.textContent).toContain('NZ$19.99');
  vi.resetModules();
  vi.stubEnv('VITE_APP_STORE_URL','https://apps.apple.com/nz/app/waybi/id123456');
  await import('../src/marketing');
  expect(document.querySelector('.launch-badge')?.textContent).toBe('Launch price NZ$9.99 until 20 January, then NZ$19.99');
  expect(document.querySelector('.promise-strip')?.textContent).toContain('NZ$9.99');
  expect(document.querySelector('#faq')?.textContent).toContain('Family Sharing');
  expect(document.body.innerHTML).not.toContain('{price}');
  vi.resetModules();
  vi.setSystemTime(new Date('2027-01-21T00:00:00Z'));
  await import('../src/marketing');
  expect(document.querySelector('.launch-badge')).toBeNull();
  expect(document.querySelector('.app-card-waybi')?.textContent).toContain('NZ$19.99 once');
});
it('router displays a recoverable page when the selected surface cannot load', async () => {
  vi.doMock('../src/marketing',()=>{throw new Error('offline bundle');});
  vi.spyOn(console,'error').mockImplementation(()=>{});
  history.replaceState(null,'','/');
  document.body.innerHTML='<div id="app" hidden></div>';
  await import('../src/router');
  await vi.waitFor(()=>expect(document.body.textContent).toContain('Waybi could not load'));
  expect(document.querySelector<HTMLAnchorElement>('a')?.getAttribute('href')).toBe('/');
  vi.doUnmock('../src/marketing');
});
it('the navigator HTML contains every bound control and accessible modal targets', () => {
  const html=readFileSync('index.html','utf8');
  const source=readFileSync('src/main.ts','utf8');
  const ids=[...source.matchAll(/\$\('([^']+)'\)/g)].map(m=>m[1]);
  const missing=[...new Set(ids)].filter(id=>!html.includes('id="'+id+'"'));
  expect(missing).toEqual([]);
});
