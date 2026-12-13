// Custom Flutter bootstrap — intentionally omits serviceWorkerSettings so no
// service worker is registered. The default offline-first SW serves stale
// bundles after deploys; without it, Hosting's no-cache headers keep clients
// on the latest build.
{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load();
