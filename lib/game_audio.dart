import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'web_sfx.dart';

/// Sound effects + looping background music.
class GameAudio {
  static const _sfxNames = [
    'jump',
    'double_jump',
    'bone',
    'milestone',
    'hit',
    'game_over',
    'bark',
    'hurt',
    'powerup',
    'smash',
    'combo',
  ];

  final AudioPlayer _bgm = AudioPlayer(playerId: 'bgm');
  final Map<String, AudioPlayer> _sfx = {};
  bool muted = false; // quick mute (speaker button / M)
  bool _bgmStarted = false;

  // Settings page
  bool bgmOn = true;
  bool sfxOn = true;
  double bgmVolume = 0.5; // 0..1
  double sfxVolume = 0.8; // 0..1

  /// Sound effects whose file is already loaded in their player.
  final Set<String> _ready = {};

  bool get _bgmAllowed => !muted && bgmOn;

  /// Web: the music is looped with Web Audio (web/index.html). HTML <audio>
  /// went silent in the installed PWA and stuttered on iPhone Safari.
  bool get _webBgm => kIsWeb && webSfxAvailable();

  /// True while the music is supposed to be playing (a run is in progress).
  /// If the player stops on its own while this is set, it is resumed.
  bool _wantBgm = false;
  DateTime _lastHeal = DateTime.fromMillisecondsSinceEpoch(0);
  StreamSubscription<PlayerState>? _bgmWatch;

  Future<void> init() async {
    // Let the music and the sound effects play together. By default every
    // player asks Android for "audio focus", so each jump / bone sound made
    // the music player lose focus and stop.
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (e) {
      debugPrint('Audio context not set: $e');
    }
    try {
      await _bgm.setReleaseMode(ReleaseMode.loop);
      await _bgm.setVolume(bgmVolume);
      // Safety net: if the music stops by itself during a run, start it again.
      _bgmWatch = _bgm.onPlayerStateChanged.listen((state) {
        final stoppedByItself = state == PlayerState.paused ||
            state == PlayerState.stopped ||
            state == PlayerState.completed;
        final now = DateTime.now();
        if (_wantBgm && _bgmAllowed && stoppedByItself &&
            now.difference(_lastHeal).inMilliseconds > 800) {
          _lastHeal = now;
          _bgm.resume().catchError((_) {});
        }
      });
      // Register every player first, then load all sounds side by side.
      // On the web a browser may hold back a download until the first tap;
      // loading one file must never block the others, and play() must work
      // even if a file has not finished loading yet.
      // Web: decode all sound effects into memory for instant playback.
      // (HTML <audio> takes ~0.2 s to start on iPhone Safari and froze the
      // game on every jump / bone.)
      if (kIsWeb) webSfxLoad(_sfxNames);
      if (_webBgm) webBgmLoad();
      final loads = <Future<void>>[if (!_webBgm) _load(_bgm, 'bgm')];
      for (final name in _sfxNames) {
        final p = AudioPlayer(playerId: 'sfx_$name');
        if (!kIsWeb) await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _sfx[name] = p;
        loads.add(_load(p, name));
      }
      await Future.wait(loads);
    } catch (e) {
      debugPrint('Audio init failed: $e');
    }
  }

  Future<void> _load(AudioPlayer p, String name) async {
    try {
      await p
          .setSource(AssetSource('audio/$name.wav'))
          .timeout(const Duration(seconds: 8));
      _ready.add(name);
    } catch (e) {
      debugPrint('Preload of $name skipped: $e'); // play() loads it on demand
    }
  }

  bool _webUnlocked = false;

  /// iOS Safari only lets a sound start inside a tap. Call this from the
  /// LET'S RUN! tap: every sound effect is played once silently, so later
  /// jump / bone sounds (triggered mid-run) are allowed to play.
  void unlockWeb() {
    if (!kIsWeb || _webUnlocked || muted || !sfxOn) return;
    if (webSfxAvailable()) return; // Web Audio unlocks itself on the first tap
    _webUnlocked = true;
    for (final e in _sfx.entries) {
      final p = e.value;
      p
          .play(AssetSource('audio/${e.key}.wav'), volume: 0)
          .then((_) {
            _ready.add(e.key);
            return p.stop();
          })
          .catchError((_) {});
    }
  }

  Future<void> play(String name, {double volume = 1.0}) async {
    if (muted || !sfxOn) return;
    final p = _sfx[name];
    if (p == null) return;
    final v = (volume * sfxVolume).clamp(0.0, 1.0);
    if (kIsWeb && webSfxPlay(name, v)) return; // instant, no stutter
    try {
      if (!kIsWeb) {
        // Android low-latency players (SoundPool) never report that a sound
        // finished, so the player stays "playing" and the next play()/resume()
        // is ignored (the jump sound went silent after the first jump).
        // stop() clears that state and the old stream; resume() then starts
        // a fresh stream of the already-loaded sound.
        if (_ready.contains(name)) {
          await p.stop();
          await p.setVolume(v);
          await p.resume();
        } else {
          await p.play(AssetSource('audio/$name.wav'), volume: v);
          _ready.add(name);
        }
      } else if (!_ready.contains(name)) {
        // Not loaded yet (browser held back the preload): load + play once,
        // inside the tap. After this the file stays loaded in the player.
        await p.play(AssetSource('audio/$name.wav'), volume: v);
        _ready.add(name);
      } else {
        // Already loaded: just rewind and play. Re-setting the source on
        // every jump made Safari reload the file and stutter.
        await p.setVolume(v);
        await p.seek(Duration.zero);
        await p.resume();
      }
    } catch (e) {
      debugPrint('SFX $name failed: $e');
    }
  }

  /// Must be called from a user gesture on web (autoplay policy).
  Future<void> startBgm() async {
    if (!_bgmAllowed) return;
    _wantBgm = true;
    if (_webBgm && webBgmPlay(bgmVolume)) return;
    try {
      if (!_bgmStarted) {
        _bgmStarted = true;
        // First start: load + play in one call (works even if the preload
        // was held back by the browser).
        await _bgm.play(AssetSource('audio/bgm.wav'), volume: bgmVolume);
      } else if (_bgm.state != PlayerState.playing) {
        await _bgm.resume();
      }
    } catch (e) {
      debugPrint('BGM failed: $e');
    }
  }

  Future<void> pauseBgm() async {
    _wantBgm = false; // set before pausing so the safety net does not undo it
    if (_webBgm) {
      webBgmPause();
      return;
    }
    try {
      await _bgm.pause();
    } catch (_) {}
  }

  Future<void> restartBgm() async {
    if (!_bgmAllowed) return;
    _wantBgm = true;
    if (_webBgm && webBgmPlay(bgmVolume, restart: true)) return;
    try {
      if (!_bgmStarted) {
        _bgmStarted = true;
        await _bgm.play(AssetSource('audio/bgm.wav'), volume: bgmVolume);
      } else {
        await _bgm.seek(Duration.zero);
        await _bgm.resume();
      }
    } catch (_) {}
  }

  Future<void> setBgmOn(bool on, {required bool playing}) async {
    bgmOn = on;
    if (!on) {
      await pauseBgm();
    } else if (playing) {
      await startBgm();
    }
  }

  Future<void> setBgmVolume(double v) async {
    bgmVolume = v;
    if (_webBgm) webBgmVolume(v);
    try {
      await _bgm.setVolume(v);
    } catch (_) {}
  }

  void setSfxVolume(double v) => sfxVolume = v;

  Future<void> toggleMute({required bool playing}) async {
    muted = !muted;
    if (muted) {
      await pauseBgm();
    } else if (playing) {
      await startBgm();
    }
  }

  void dispose() {
    _bgmWatch?.cancel();
    _bgm.dispose();
    for (final p in _sfx.values) {
      p.dispose();
    }
  }
}
