import 'dart:js_interop';

// `window.rrSfx` is defined in web/index.html.
@JS('rrSfx')
external JSObject? get _engine;

@JS('rrSfx.load')
external void _load(JSString names);

@JS('rrSfx.play')
external JSBoolean _play(JSString name, JSNumber volume);

bool webSfxAvailable() => _engine != null;

void webSfxLoad(List<String> names) {
  if (_engine == null) return;
  _load(names.join(',').toJS);
}

/// Returns false if the sound is not decoded yet (caller falls back).
bool webSfxPlay(String name, double volume) {
  if (_engine == null) return false;
  return _play(name.toJS, volume.toJS).toDart;
}

@JS('rrOnVisibility')
external set _visibilityCallback(JSFunction? f);

/// Calls [cb] with `true` when the browser tab is hidden / minimised,
/// `false` when it is visible again.
void onPageVisibility(void Function(bool hidden) cb) {
  _visibilityCallback = ((JSBoolean hidden) => cb(hidden.toDart)).toJS;
}

// ---- background music (Web Audio loop, see web/index.html) ----

@JS('rrSfx.bgmLoad')
external void _bgmLoad();

@JS('rrSfx.bgmPlay')
external JSBoolean _bgmPlay(JSNumber volume, JSBoolean restart);

@JS('rrSfx.bgmPause')
external void _bgmPause();

@JS('rrSfx.bgmVolume')
external void _bgmVolume(JSNumber volume);

void webBgmLoad() {
  if (_engine != null) _bgmLoad();
}

/// Returns false when Web Audio is not available (caller falls back).
bool webBgmPlay(double volume, {bool restart = false}) {
  if (_engine == null) return false;
  return _bgmPlay(volume.toJS, restart.toJS).toDart;
}

void webBgmPause() {
  if (_engine != null) _bgmPause();
}

void webBgmVolume(double volume) {
  if (_engine != null) _bgmVolume(volume.toJS);
}
