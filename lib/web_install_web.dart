import 'dart:js_interop';

// `window.rrInstall` is defined in web/index.html.
@JS('rrInstall')
external JSObject? get _install;

@JS('rrInstall.standalone')
external JSBoolean _standalone();

@JS('rrInstall.platform')
external JSString _platform();

@JS('rrInstall.canPrompt')
external JSBoolean _canPrompt();

@JS('rrInstall.prompt')
external JSBoolean _prompt();

@JS('rrInstall.open')
external void _open(JSString url);

/// True when the page already runs as an installed app (home screen icon).
bool installIsStandalone() => _install == null || _standalone().toDart;

/// 'android', 'ios' or 'desktop'.
String installPlatform() => _install == null ? 'desktop' : _platform().toDart;

/// True when the browser offers its one-tap "Install app" prompt.
bool installCanPrompt() => _install != null && _canPrompt().toDart;

/// Shows the browser's install prompt. Returns false if not available.
bool installPrompt() => _install != null && _prompt().toDart;

void installOpen(String url) {
  if (_install != null) _open(url.toJS);
}
