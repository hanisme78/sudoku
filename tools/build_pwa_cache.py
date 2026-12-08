"""Run after flutter build web. Generate versioned, atomic offline cache."""
from pathlib import Path
import hashlib
import json
from urllib.parse import quote

root = Path('build/web')
assert (root / 'main.dart.js').is_file(), 'Build Flutter web first'
files = sorted(p for p in root.rglob('*') if p.is_file() and p.name not in {'sudoku-sw.js', 'flutter_service_worker.js', '.nojekyll'} and p.suffix != '.map')
assert any(p.name == 'Pretendard-Regular.otf' for p in files), 'Korean font missing from build'
assert any(p.name == 'Pretendard-Bold.otf' for p in files), 'Bold Korean font missing from build'
assert any(p.name == 'Roboto.ttf' for p in files), 'Roboto font missing from build'
h = hashlib.sha256()
for p in files:
    h.update(p.relative_to(root).as_posix().encode())
    h.update(p.read_bytes())
version = h.hexdigest()[:20]
paths = ['./'] + ['./' + quote(p.relative_to(root).as_posix()) for p in files]
script = '''const PREFIX = 'sudoku-pwa:' + self.registration.scope + ':';
const CACHE = PREFIX + VERSION;
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(FILES.map(path => new Request(new URL(path, self.registration.scope), {cache: 'reload'})));
  })());
});
self.addEventListener('message', event => {
  if (event.data?.type === 'SUDOKU_ACTIVATE') event.waitUntil(self.skipWaiting());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(PREFIX) && key !== CACHE) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET' || !req.url.startsWith(self.registration.scope)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    if (req.mode === 'navigate') return (await cache.match(new URL('./index.html', self.registration.scope))) || fetch(req);
    return (await cache.match(req, {ignoreSearch: true})) || fetch(req);
  })());
});
'''
(root / 'sudoku-sw.js').write_text('const VERSION = '+json.dumps(version)+';\nconst FILES = '+json.dumps(paths)+';\n'+script, encoding='utf-8')
(root / '.nojekyll').touch()
print(f'Offline cache: {len(paths)} URLs, version {version}')
