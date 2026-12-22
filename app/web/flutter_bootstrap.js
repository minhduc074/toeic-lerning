{{flutter_js}}
{{flutter_build_config}}

// Cache the app shell so the web app can be reopened while offline.
if ('serviceWorker' in navigator) {
  navigator.serviceWorker
    .register('service_worker.js')
    .catch((error) => console.warn('Service worker registration failed:', error));
}

// One-time rescue for browsers stuck on the immutable-cached M1 build:
// load main.dart.js under a fresh cache key. Harmless afterwards because
// hosting now serves everything with Cache-Control: no-cache.
if (_flutter.buildConfig && _flutter.buildConfig.builds) {
  for (const b of _flutter.buildConfig.builds) {
    b.mainJsPath = 'main.dart.js?v=2';
  }
}

// Remove the HTML splash (index.html) once the first Flutter frame is ready.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    const splash = document.getElementById('splash');
    if (splash) {
      splash.style.opacity = '0';
      setTimeout(() => splash.remove(), 250);
    }
  },
});
