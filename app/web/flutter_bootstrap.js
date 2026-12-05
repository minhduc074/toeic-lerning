{{flutter_js}}
{{flutter_build_config}}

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
