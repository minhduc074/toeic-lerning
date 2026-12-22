// Minimal app-shell cache so the web app (and downloaded offline packs) can be
// opened again without a network connection. Same-origin GETs are network-first
// with a cache fallback; Firebase/Storage requests are cross-origin and are
// left untouched.
const CACHE_NAME = 'toeic-app-shell-v1';
const CORE = [
  '/',
  '/index.html',
  '/flutter_bootstrap.js',
  '/manifest.json',
  '/main.dart.js?v=2',
  '/flutter.js',
  // CanvasKit is served locally (build with --no-web-resources-cdn) so the
  // engine can start offline. Both variants are cached: Chrome uses
  // chromium/, Safari/Firefox use the top-level build.
  '/canvaskit/canvaskit.js',
  '/canvaskit/canvaskit.wasm',
  '/canvaskit/chromium/canvaskit.js',
  '/canvaskit/chromium/canvaskit.wasm',
  '/assets/FontManifest.json',
  '/assets/assets/fonts/BeVietnamPro-Regular.ttf',
  '/assets/assets/fonts/BeVietnamPro-Medium.ttf',
  '/assets/assets/fonts/BeVietnamPro-SemiBold.ttf',
  '/assets/assets/fonts/BeVietnamPro-Bold.ttf',
  '/assets/assets/fonts/BeVietnamPro-Italic.ttf',
  '/assets/fonts/MaterialIcons-Regular.otf',
  '/assets/fonts/fallback/Roboto-Regular.ttf',
  '/assets/packages/cupertino_icons/assets/CupertinoIcons.ttf',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE_NAME);
      await Promise.allSettled(CORE.map((url) => cache.add(url)));
      await self.skipWaiting();
    })(),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(
        keys.filter((key) => key !== CACHE_NAME).map((key) => caches.delete(key)),
      );
      await self.clients.claim();
    })(),
  );
});

async function networkFirst(request, cacheKey) {
  const cache = await caches.open(CACHE_NAME);
  const key = cacheKey || request;
  try {
    const response = await fetch(request, { cache: 'no-store' });
    if (response && response.ok) {
      await cache.put(key, response.clone());
    }
    return response;
  } catch (error) {
    const cached = await cache.match(key);
    if (cached) return cached;
    throw error;
  }
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (request.mode === 'navigate') {
    event.respondWith(networkFirst(request, '/index.html'));
    return;
  }
  event.respondWith(networkFirst(request));
});
