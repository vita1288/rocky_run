/// "Get the app" helpers for the web version (see web/index.html).
/// On Android / Windows builds this is a stub: the game is already an app.
export 'web_install_stub.dart' if (dart.library.js_interop) 'web_install_web.dart';
