import 'dart:io' show exit;
import 'dart:math' show max, min;

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_save.dart';
import 'game.dart';
import 'game_audio.dart';
import 'pages/how_to_play_page.dart';
import 'pages/leaderboard_page.dart';
import 'pages/settings_page.dart';
import 'painters.dart';
import 'rocky_sprites.dart';
import 'strings.dart';
import 'web_install.dart';
import 'web_sfx.dart';
import 'ui/art_icon.dart';
import 'ui/style.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const RockyRunApp());
}

class RockyRunApp extends StatelessWidget {
  const RockyRunApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rocky Run',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: kAccent),
      home: const GameScreen(),
    );
  }
}

/// The game itself: world, score bar, title / game-over cards.
/// How to Play and Settings are separate pages (see lib/pages/).
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Saved preferences keys
  static const _kHighScore = 'rocky_run_high_score';
  static const _kBgmOn = 'rocky_run_bgm_on';
  static const _kSfxOn = 'rocky_run_sfx_on';
  static const _kBgmVol = 'rocky_run_bgm_volume';
  static const _kSfxVol = 'rocky_run_sfx_volume';
  static const _kLangId = 'rocky_run_lang_id';
  // Which Google account earned the best score saved on this device.
  static const _kBestOwner = 'rocky_run_best_owner';

  final RockyRunGame _game = RockyRunGame();
  final GameAudio _audio = GameAudio();
  final FocusNode _focus = FocusNode();
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0); // repaints the world
  Object? _hudKey; // what the score bar / cards last showed
  double _sinceHud = 0;
  Size? _screen; // last screen size applied to the world
  bool _spritesReady = false;
  bool _paused = false; // run paused (app/tab hidden or Back pressed)
  Duration _last = Duration.zero;
  // ---- performance ----
  // 120 Hz phones (e.g. Sharp Aquos Sense 9) asked for 120 redraws a second,
  // which dropped frames while screen recording / in hard mode. The world is
  // redrawn at most ~60 times a second; the game itself still ticks every frame.
  // Frame pacing: on fast screens (90-144 Hz) that a browser / phone can't
  // fill every refresh, draw every 2nd refresh instead (steady 50-72 fps).
  // An even rhythm looks smooth; alternating fast/slow frames looks laggy.
  double _vsync = 1; // shortest frame time seen = the screen's refresh time
  int _paintEvery = 1;
  int _frameNo = 0;
  double _paceTime = 0;
  int _paceFrames = 0;
  int _paceMissed = 0;
  // Sustained slow frames switch the painter to a lighter mode for the session.
  double _perfTime = 0;
  int _perfFrames = 0;
  int _perfSlow = 0;
  SharedPreferences? _prefs;
  bool _pageOpen = false; // a How to Play / Settings page is on top

  // ---------------- lifecycle ----------------

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // iPhone Safari is the slowest place the game runs: start in the lighter
    // drawing mode there instead of waiting for slow frames to switch it on.
    if (kIsWeb && installPlatform() == 'ios') GamePainter.lite = true;
    _game.onSfx = (name) => _audio.play(name);
    _game.onGameOver = _handleGameOver;
    _audio.init();
    _ticker = createTicker(_tick)..start();
    // Web: browsers don't always report a hidden tab to Flutter, so listen to
    // the page's visibility directly (see web/index.html).
    onPageVisibility((hidden) => hidden ? _goBackground() : null);
    RockySprites.load(); // painted Rocky frames, if added to assets/sprites/
    _loadPrefs().then((_) async {
      await CloudSave.init();
      // Already signed in from an earlier visit: pull the cloud best score.
      // (not awaited: a slow network must never hold up the game)
      if (CloudSave.user != null) _syncBest();
      // The title screen shows first; only the PLAY button opens How to Play.
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only react when the app really goes to the background. `inactive` also
    // fires for short interruptions (notification shade, system dialogs), and
    // pausing there made the music stop unexpectedly on Android.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _goBackground();
    }
    // On return the run stays paused; the player taps to continue (music too).
  }

  /// App minimised / tab hidden: stop the music and pause a running game.
  void _goBackground() {
    _audio.pauseBgm();
    if (_game.state == GameState.playing && !_paused) {
      setState(() => _paused = true);
    }
  }

  void _resume() {
    setState(() => _paused = false);
    _audio.startBgm();
    _focus.requestFocus();
  }

  /// Phone Back button, iPhone swipe-back on the web, or Esc:
  /// run → pause · paused / game over → title · title → ask before closing.
  void _onBack() {
    if (_pageOpen) return;
    switch (_game.state) {
      case GameState.playing:
        if (_paused) {
          _paused = false;
          _backToTitle();
        } else {
          _goBackground();
        }
      case GameState.over:
        _backToTitle();
      case GameState.ready:
        if (!kIsWeb) _confirmExit();
    }
  }

  Future<void> _confirmExit() async {
    final exitNow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Exit Rocky Run?', 'Keluar dari Rocky Run?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: accentFilled,
            child: Text(tr('Exit', 'Keluar')),
          ),
        ],
      ),
    );
    if (exitNow == true) _exitGame();
    _focus.requestFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _frame.dispose();
    _audio.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---------------- saved settings ----------------

  Future<void> _loadPrefs() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      _game.highScore = p.getInt(_kHighScore) ?? 0;
      _audio
        ..bgmOn = p.getBool(_kBgmOn) ?? true
        ..sfxOn = p.getBool(_kSfxOn) ?? true;
      await _audio.setBgmVolume(p.getDouble(_kBgmVol) ?? 0.5);
      _audio.setSfxVolume(p.getDouble(_kSfxVol) ?? 0.8);
      useIndonesian = p.getBool(_kLangId) ?? false;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _saveSettings() {
    _prefs
      ?..setBool(_kBgmOn, _audio.bgmOn)
      ..setBool(_kSfxOn, _audio.sfxOn)
      ..setDouble(_kBgmVol, _audio.bgmVolume)
      ..setDouble(_kSfxVol, _audio.sfxVolume)
      ..setBool(_kLangId, useIndonesian);
  }

  // ---------------- game loop ----------------

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // Allow steps up to 1/15 s so slower devices (e.g. iPhone Safari) keep
    // real-time speed instead of slowing down; longer hitches are capped.
    if (dt > 1 / 15) dt = 1 / 15;
    if (dt <= 0 || _paused) return;
    _game.tick(dt); // fixed small steps: same movement on every device
    // While not running (title, How to Play, game over), prepare Rocky's
    // animation frames a few at a time so jumps never stutter mid-run.
    if (!_spritesReady && _game.state != GameState.playing) {
      final rocky = PoodleDrawer.warmUpStep();
      final world = GamePainter.warmUpStep();
      _spritesReady = rocky && world;
    }
    // refresh time: follows the fastest frames, slowly forgets old ones
    if (dt >= 0.004 && dt < _vsync) {
      _vsync = dt;
    } else {
      _vsync += (min(dt, 0.05) - _vsync) * 0.002;
    }
    if (_game.state == GameState.playing && _paintEvery == 1 && _vsync < 0.0125) {
      _paceTime += dt;
      _paceFrames++;
      if (dt > _vsync * 1.5) _paceMissed++;
      if (_paceTime >= 2) {
        // more than 1 in 12 frames late: switch to every 2nd refresh
        if (_paceMissed * 12 > _paceFrames) _paintEvery = 2;
        _paceTime = 0;
        _paceFrames = 0;
        _paceMissed = 0;
      }
    }
    _frameNo++;
    if (_paintEvery == 1 || _frameNo % _paintEvery == 0) {
      _frame.value++; // redraw the game world only (cheap)
    }
    if (_game.state == GameState.playing && !GamePainter.lite) {
      _perfTime += dt;
      _perfFrames++;
      if (dt > 1 / 40) _perfSlow++;
      if (_perfTime >= 3) {
        if (_perfSlow > _perfFrames * 0.25) GamePainter.lite = true;
        _perfTime = 0;
        _perfFrames = 0;
        _perfSlow = 0;
      }
    }

    // Rebuild the widgets (score bar, title / game-over cards) only when what
    // they show changes, and the running score at most 10 times a second.
    _sinceHud += dt;
    final hud = (
      _game.state,
      _game.lives,
      _game.bonesCollected,
      _game.highScore,
      _game.overTime > 0.7,
      _game.hardModeBanner > 0,
      _game.zoneBanner > 0,
      _game.comboMultiplier,
      _game.shieldTime > 0,
      _game.magnetTime > 0,
      _paused,
    );
    if (hud != _hudKey || _sinceHud >= 0.1) {
      _hudKey = hud;
      _sinceHud = 0;
      setState(() {});
    }
  }

  /// Applies the screen size to the game world.
  /// iOS Safari grows / shrinks the page height while its address bar hides or
  /// shows. Mid-run that would move the ground under Rocky, so height-only
  /// changes are ignored during a run (rotation / width changes still apply).
  void _fitWorld(double w, double h) {
    final prev = _screen;
    if (prev != null) {
      final sameWidth = (prev.width - w).abs() < 1;
      final sameHeight = (prev.height - h).abs() < 1;
      if (sameWidth && sameHeight) return;
      final addressBarOnly =
          sameWidth && (prev.height - h).abs() < prev.height * 0.25;
      if (addressBarOnly && _game.state == GameState.playing) return;
    }
    _screen = Size(w, h);
    // Keep at least 640 world units of width so rocks are visible early,
    // even on a narrow portrait phone (the world just zooms out).
    final scale = (w / 640).clamp(0.05, 1.0);
    _game.viewScale = scale;
    _game.size = Size(w / scale, h / scale);
  }

  void _handleGameOver() {
    _audio.pauseBgm();
    if (!_game.completed) {
      Future.delayed(const Duration(milliseconds: 300), () => _audio.play('game_over'));
    }
    _prefs?.setInt(_kHighScore, _game.highScore);
    if (_game.newRecord) _saveCloudBest();
  }

  // ---------------- Google sign-in / cloud best score ----------------

  /// Syncs the best score with the signed-in account.
  /// The device's best is only merged into the account that earned it (or
  /// into the first account after playing signed out). Switching to another
  /// Google account on the same device must never copy a score across.
  Future<void> _syncBest() async {
    final uid = CloudSave.user?.uid;
    if (uid == null) return;
    try {
      final cloud = await CloudSave.loadBest();
      final owner = _prefs?.getString(_kBestOwner);
      final localCounts = owner == null || owner == uid;
      final best = localCounts ? max(cloud, _game.highScore) : cloud;
      _game.highScore = best;
      await _prefs?.setInt(_kHighScore, best);
      await _prefs?.setString(_kBestOwner, uid);
      if (best > cloud) {
        await CloudSave.saveBest(best);
      } else {
        await CloudSave.refreshName();
      }
    } catch (e) {
      debugPrint('Cloud sync failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveCloudBest() async {
    if (CloudSave.user == null) return;
    try {
      await CloudSave.saveBest(_game.highScore);
    } catch (e) {
      debugPrint('Cloud save failed: $e');
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  Future<bool> _signIn() async {
    try {
      final u = await CloudSave.signIn();
      if (u == null) return false;
      await _syncBest();
      _toast(tr('Signed in. Your best score is saved to your Google account.',
          'Berhasil masuk. Skor terbaikmu tersimpan di akun Google.'));
      return true;
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      _toast(tr('Sign-in didn\'t work. Please try again.', 'Gagal masuk. Coba lagi ya.'));
      return false;
    } finally {
      _focus.requestFocus();
    }
  }

  Future<void> _signOut() async {
    try {
      await CloudSave.signOut();
    } catch (_) {}
    _toast(tr('Signed out. Your best score stays on this device.',
        'Sudah keluar. Skor terbaik tetap tersimpan di perangkat ini.'));
    if (mounted) setState(() {});
  }

  /// Sign out, then open Google's account chooser to pick another account.
  Future<bool> _switchAccount() async {
    try {
      await CloudSave.signOut();
    } catch (_) {}
    if (mounted) setState(() {});
    return _signIn();
  }

  Future<bool> _deleteAccount() async {
    try {
      await CloudSave.deleteAccount();
      _toast(tr('Your account and saved progress were deleted.',
          'Akun dan progres tersimpan sudah dihapus.'));
      if (mounted) setState(() {});
      return true;
    } catch (e) {
      debugPrint('Delete account failed: $e');
      _toast(tr('Couldn\'t delete the account. Please try again.',
          'Gagal menghapus akun. Coba lagi ya.'));
      return false;
    }
  }

  void _startRun() {
    if (_game.state == GameState.playing) return;
    final firstRun = _game.state == GameState.ready;
    _audio.unlockWeb(); // iPhone Safari: allow sound effects during the run
    _game.start();
    _audio.play('bark');
    firstRun ? _audio.startBgm() : _audio.restartBgm();
  }

  void _backToTitle() {
    _audio.pauseBgm();
    setState(_game.backToTitle);
    _focus.requestFocus();
  }

  Future<void> _exitGame() async {
    await _audio.pauseBgm();
    final mobile = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (mobile) {
      await SystemNavigator.pop(); // close the app on Android / iOS
    } else {
      exit(0); // close the window on Windows / macOS / Linux
    }
  }

  // ---------------- pages ----------------

  /// Shown before every run. LET'S RUN! starts the run; ✕ / BACK goes to the title.
  Future<void> _openHowToPlay() async {
    if (_pageOpen || _game.state == GameState.playing) return;
    _pageOpen = true;
    final run = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const HowToPlayPage()),
    );
    _pageOpen = false;
    if (!mounted) return;
    _focus.requestFocus();
    if (run == true) {
      _startRun();
    } else if (_game.state == GameState.over) {
      _backToTitle();
    }
  }

  Future<void> _openSettings() async {
    if (_pageOpen || _game.state == GameState.playing) return;
    _pageOpen = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          audio: _audio,
          bestScore: _game.highScore,
          onSave: _saveSettings,
          onSignIn: _signIn,
          onSignOut: _signOut,
          onSwitchAccount: _switchAccount,
          onDeleteAccount: _deleteAccount,
        ),
      ),
    );
    _pageOpen = false;
    if (!mounted) return;
    _focus.requestFocus();
    setState(() {}); // language / account may have changed
  }

  Future<void> _openLeaderboard() async {
    if (_pageOpen || _game.state == GameState.playing || !CloudSave.available) return;
    _pageOpen = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LeaderboardPage(myBest: _game.highScore, onSignIn: _signIn),
      ),
    );
    _pageOpen = false;
    if (!mounted) return;
    _focus.requestFocus();
    setState(() {});
  }

  // ---------------- input ----------------

  void _press() {
    if (_paused) {
      _resume(); // the tap only continues; it doesn't also jump
      return;
    }
    // Taps only jump during a run. On the title and game-over screens a tap
    // does nothing: only the PLAY / RUN AGAIN buttons open the next page.
    if (_game.state == GameState.playing) _game.jump();
  }

  /// Space / Enter on the title or game-over screen = the PLAY button.
  void _keyPlay() {
    if (_paused) {
      _resume();
      return;
    }
    switch (_game.state) {
      case GameState.playing:
        _game.jump();
      case GameState.ready:
        _openHowToPlay();
      case GameState.over:
        if (_game.overTime > 0.7) _openHowToPlay();
    }
  }

  void _release() => _game.releaseJump();

  void _toggleMute() {
    _audio.toggleMute(playing: _game.state == GameState.playing);
    setState(() {});
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final k = event.logicalKey;
    if (event is KeyDownEvent) {
      if (k == LogicalKeyboardKey.keyM) {
        _toggleMute();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyH) {
        _openHowToPlay();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyS) {
        _openSettings();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.escape) {
        _onBack();
        return KeyEventResult.handled;
      }
    }
    final isJumpKey = k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.keyW;
    if (!isJumpKey) return KeyEventResult.ignored;
    if (event is KeyDownEvent) _keyPlay();
    if (event is KeyUpEvent) _release();
    return KeyEventResult.handled;
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final playing = _game.state == GameState.playing;
    // Android Back button: during a run or on game over -> back to the title.
    // On the title screen it closes the app as usual.
    // Never let the system close the game directly; _onBack decides.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: LayoutBuilder(builder: (context, c) {
          _fitWorld(c.maxWidth, c.maxHeight);
          return Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _press(),
                onPointerUp: (_) => _release(),
                // iOS can cancel a touch (e.g. a system gesture); treat it as
                // a release so a held high jump never gets stuck.
                onPointerCancel: (_) => _release(),
                // Own layer: the world redraws every frame without repainting
                // the score bar / buttons, and the score bar's 10x/s rebuilds
                // never repaint the world.
                child: RepaintBoundary(
                  child: CustomPaint(painter: GamePainter(_game, repaint: _frame)),
                ),
              ),
              IgnorePointer(child: RepaintBoundary(child: _scoreBar(playing))),
              if (_paused && playing) Positioned.fill(child: _pausedCard()),
              if (_game.hardModeBanner > 0)
                IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: gameLabel(
                        tr('HARD MODE!', 'MODE SULIT!'), 38,
                        color: const Color(0xFFFF6A3D), outline: true),
                  ),
                ),
              if (_game.zoneBanner > 0 && playing)
                IgnorePointer(
                  child: RepaintBoundary(child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          gameLabel(tr('NEW WORLD', 'DUNIA BARU'), 16,
                              color: Colors.white, outline: true),
                          gameLabel(RockyRunGame.zoneName(_game.zoneIndex), 32,
                              color: kGold, outline: true),
                        ],
                      ),
                    ),
                  )),
                ),
              if (!playing)
                _game.state == GameState.over ? _gameOverCard() : _titleCard(),
              Positioned(top: 0, right: 0, child: SafeArea(child: _cornerButtons(playing))),
            ],
          );
        }),
      ),
      ),
    );
  }

  Widget _cornerButtons(bool playing) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!playing) ...[
            ChunkyIconButton(
              onPressed: _openHowToPlay,
              icon: Icons.question_mark_rounded,
              tooltip: ctl(tr('How to play (H)', 'Cara bermain (H)'), tr('How to play', 'Cara bermain')),
            ),
            const SizedBox(width: 8),
            ChunkyIconButton(
              onPressed: _openSettings,
              icon: Icons.settings_rounded,
              tooltip: ctl(tr('Settings (S)', 'Pengaturan (S)'), tr('Settings', 'Pengaturan')),
            ),
            const SizedBox(width: 8),
          ],
          ChunkyIconButton(
            onPressed: _toggleMute,
            icon: _audio.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            tooltip: ctl(tr('Mute (M)', 'Bisukan (M)'), tr('Mute', 'Bisukan')),
          ),
          if (playing && !_paused) ...[
            const SizedBox(width: 8),
            ChunkyIconButton(
              onPressed: _goBackground,
              icon: Icons.pause_rounded,
              color: kAccent,
              iconColor: kCream,
              tooltip: ctl(tr('Pause (Esc)', 'Jeda (Esc)'), tr('Pause', 'Jeda')),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- score bar (top-left chips) ----------------

  static const _chip = kChip;
  static const _tabular = [FontFeature.tabularFigures()];

  Widget _scoreBar(bool playing) {
    return SafeArea(
      child: Padding(
        // leave room for the corner buttons (1 while playing, 3 otherwise)
        padding: EdgeInsets.fromLTRB(12, 10, playing ? 128 : 176, 0),
        child: Align(
          alignment: Alignment.topLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _scoreChip(),
                const SizedBox(width: 8),
                _bonesChip(),
                const SizedBox(width: 8),
                _heartsChip(),
                if (playing && _game.shieldTime > 0) ...[
                  const SizedBox(width: 8),
                  _powerChip(ArtKind.shield, _game.shieldTime / RockyRunGame.shieldDuration,
                      const Color(0xFF4FC3F7)),
                ],
                if (playing && _game.magnetTime > 0) ...[
                  const SizedBox(width: 8),
                  _powerChip(ArtKind.magnet, _game.magnetTime / RockyRunGame.magnetDuration,
                      const Color(0xFFFFB300)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreChip() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 16, 6),
      decoration: _chip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.pets, size: 13, color: kAccent),
            const SizedBox(width: 4),
            Text(tr('SCORE', 'SKOR'),
                style: const TextStyle(
                    color: kMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4)),
          ]),
          Text('${_game.score}',
              style: const TextStyle(
                  fontFamily: kGameFont,
                  color: kInk,
                  fontSize: 27,
                  height: 1.1,
                  fontFeatures: _tabular)),
          // Best updates live once the current run beats it.
          Text('${tr('BEST', 'TERBAIK')} ${max(_game.highScore, _game.score)}',
              style: const TextStyle(
                  color: kMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  fontFeatures: _tabular)),
        ],
      ),
    );
  }

  Widget _bonesChip() {
    return Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      decoration: _chip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ArtIcon(ArtKind.bone, 0, size: Size(36, 30)),
          Text('×${_game.bonesCollected}',
              style: const TextStyle(
                  fontFamily: kGameFont,
                  color: kInk,
                  fontSize: 22,
                  fontFeatures: _tabular)),
          if (_game.comboMultiplier > 1) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: kAccent,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: kBrown, width: 2),
              ),
              child: Text('x${_game.comboMultiplier}',
                  style: const TextStyle(
                      fontFamily: kGameFont, color: Colors.white, fontSize: 14)),
            ),
          ],
        ],
      ),
    );
  }

  /// Active shield / magnet with a bar showing the time left.
  Widget _powerChip(ArtKind kind, double left, Color color) {
    return Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(4, 0, 10, 0),
      decoration: _chip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArtIcon(kind, 0, size: const Size(38, 38)),
          const SizedBox(width: 4),
          SizedBox(
            width: 46,
            height: 8,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: left.clamp(0.0, 1.0),
                backgroundColor: const Color(0x335A2E1C),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heartsChip() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: _chip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < RockyRunGame.maxLives; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Icon(
                i < _game.lives ? Icons.favorite : Icons.favorite_border,
                size: 23,
                color: i < _game.lives ? kHeart : const Color(0x665A2E1C),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- title / game-over cards ----------------

  Widget _card({required List<Widget> children, VoidCallback? onTap}) {
    // Scrolls when a short landscape phone can't fit the whole card.
    return Center(
      child: SingleChildScrollView(
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 22),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        decoration: creamPanel(radius: 28, border: 4, base: 7),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
        ),
      ),
    );
  }

  Widget _pausedCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _resume,
      child: Container(
        color: const Color(0x8C3A1C14),
        child: _card(children: [
          gameLabel(tr('PAUSED', 'JEDA'), 36, color: kAccent, outline: true),
          const SizedBox(height: 8),
          gameLabel(
              ctl(tr('Tap or press Space to continue', 'Ketuk atau tekan Spasi untuk lanjut'),
                  tr('Tap to continue', 'Ketuk untuk lanjut')),
              16),
          const SizedBox(height: 4),
          gameLabel(
              ctl(tr('Esc = back to title', 'Esc = kembali ke menu'),
                  tr('Back button = back to title', 'Tombol Kembali = kembali ke menu')),
              13,
              color: kMuted),
        ]),
      ),
    );
  }

  Widget _titleCard() {
    return _card(children: [
      FittedBox(
          fit: BoxFit.scaleDown,
          child: gameLabel('ROCKY RUN', 44, color: kAccent, outline: true)),
      const SizedBox(height: 8),
      gameLabel(
          tr('Help Rocky the red toy poodle dodge the rocks!',
              'Bantu Rocky si toy poodle merah menghindari batu!'),
          16),
      const SizedBox(height: 12),
      ChunkyButton(
        onPressed: _openHowToPlay,
        color: const Color(0xFF4CC26A),
        icon: Icons.play_arrow_rounded,
        fontSize: 26,
        padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 12),
        label: tr('PLAY', 'MAIN'),
      ),
      if (!isTouchDevice) ...[
        const SizedBox(height: 4),
        gameLabel(tr('or press Space', 'atau tekan Spasi'), 13, color: kMuted),
      ],
      const SizedBox(height: 10),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          ChunkyButton(
            onPressed: _openHowToPlay,
            color: Colors.white,
            textColor: kBrown,
            fontSize: 15,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            icon: Icons.help_outline_rounded,
            label: tr('How to Play', 'Cara Bermain'),
          ),
          ChunkyButton(
            onPressed: _openSettings,
            color: Colors.white,
            textColor: kBrown,
            fontSize: 15,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            icon: Icons.settings_rounded,
            label: tr('Settings', 'Pengaturan'),
          ),
          if (CloudSave.available)
            ChunkyButton(
              onPressed: _openLeaderboard,
              color: kSun,
              textColor: kBrown,
              fontSize: 15,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              icon: Icons.emoji_events_rounded,
              label: tr('Leaderboard', 'Peringkat'),
            ),
        ],
      ),
      if (CloudSave.available) ...[
        const SizedBox(height: 12),
        if (CloudSave.user == null)
          FilledButton.icon(
            onPressed: _signIn,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: kInk,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: const StadiumBorder(side: BorderSide(color: kBrown, width: 2)),
            ),
            icon: const Icon(Icons.cloud_upload_outlined, size: 20),
            label: Text(tr('Save progress with Google', 'Simpan progres dengan Google')),
          )
        else ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_done, color: Color(0xFF1F8FC4), size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${tr('Progress saved', 'Progres tersimpan')} · ${CloudSave.displayName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _switchAccount,
                style: TextButton.styleFrom(foregroundColor: kBrown),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(tr('Switch account', 'Ganti akun')),
              ),
              TextButton.icon(
                onPressed: _signOut,
                style: TextButton.styleFrom(foregroundColor: kMuted),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(tr('Sign out', 'Keluar')),
              ),
            ],
          ),
        ],
      ],
      if (kIsWeb && !installIsStandalone()) ...[
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _showGetApp,
          style: TextButton.styleFrom(foregroundColor: kBrown),
          icon: const Icon(Icons.install_mobile_rounded, size: 20),
          label: Text(tr('Get the app', 'Pasang aplikasinya'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ]);
  }

  // ---------------- "Get the app" (web only) ----------------

  /// Shareable download page and the APK file (both on the website).
  static const _apkUrl = '/rocky-run.apk';

  Future<void> _showGetApp() async {
    final platform = installPlatform();
    final canPrompt = installCanPrompt();
    Widget step(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(icon, color: kAccent, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
          ]),
        );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Get Rocky Run', 'Pasang Rocky Run')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (platform == 'ios') ...[
                Text(tr('Add it to your Home Screen to play full screen like an app:',
                    'Tambahkan ke Layar Utama agar bisa main layar penuh seperti aplikasi:')),
                const SizedBox(height: 8),
                step(Icons.ios_share, tr('1. Tap the Share button in Safari',
                    '1. Ketuk tombol Bagikan di Safari')),
                step(Icons.add_box_outlined, tr('2. Choose "Add to Home Screen"',
                    '2. Pilih "Tambah ke Layar Utama"')),
                step(Icons.check_circle_outline, tr('3. Tap "Add", then open Rocky Run from your Home Screen',
                    '3. Ketuk "Tambah", lalu buka Rocky Run dari Layar Utama')),
              ] else ...[
                Text(tr('Play full screen like a real app, straight from your home screen.',
                    'Main layar penuh seperti aplikasi sungguhan, langsung dari layar utama.')),
                const SizedBox(height: 12),
                if (canPrompt)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        installPrompt();
                      },
                      style: accentFilled,
                      icon: const Icon(Icons.add_to_home_screen),
                      label: Text(tr('Install app (1 tap)', 'Pasang aplikasi (1 ketuk)')),
                    ),
                  )
                else if (platform == 'android')
                  step(Icons.more_vert, tr('Chrome menu (⋮) → "Add to Home screen" / "Install app"',
                      'Menu Chrome (⋮) → "Tambahkan ke Layar utama" / "Instal aplikasi"')),
                // APK for every non-iPhone visitor (a PC visitor may want the
                // link for their phone, e.g. from LinkedIn / a portfolio).
                if (platform != 'ios') ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        installOpen(_apkUrl);
                      },
                      icon: const Icon(Icons.android),
                      label: Text(tr('Download APK (Android)', 'Unduh APK (Android)')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      tr('After downloading, open the file and allow "Install unknown apps" if Android asks.',
                          'Setelah diunduh, buka file-nya dan izinkan "Instal aplikasi tak dikenal" jika diminta.'),
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
                if (platform == 'desktop' && !canPrompt)
                  Text(tr('On Chrome or Edge, use the install icon in the address bar.',
                      'Di Chrome atau Edge, pakai ikon instal di bilah alamat.')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close', 'Tutup')),
          ),
        ],
      ),
    );
    _focus.requestFocus();
  }

  Widget _gameOverCard() {
    return _card(children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: _game.completed
            ? gameLabel(tr('YOU WIN! RUN COMPLETE', 'KAMU MENANG! TAMAT'), 32,
                color: kSun, outline: true)
            : gameLabel(tr('OUCH! GAME OVER', 'ADUH! KALAH'), 32,
                color: kAccent, outline: true),
      ),
      if (_game.completed) ...[
        const SizedBox(height: 4),
        gameLabel(
            tr('Rocky ran all the way to 999,999. Amazing!',
                'Rocky berlari sampai 999.999. Luar biasa!'),
            15),
      ],
      const SizedBox(height: 8),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _statTile(tr('SCORE', 'SKOR'), '${_game.score}', Icons.star_rounded),
          const SizedBox(width: 8),
          _statTile(tr('BONES', 'TULANG'), '${_game.bonesCollected}', Icons.pets),
          const SizedBox(width: 8),
          _statTile(tr('BEST', 'TERBAIK'), '${_game.highScore}', Icons.emoji_events,
              highlight: _game.newRecord),
        ],
      ),
      if (_game.bestCombo >= 5) ...[
        const SizedBox(height: 6),
        gameLabel('${tr('Best bone combo', 'Kombo tulang terbaik')}: ${_game.bestCombo}', 14,
            color: kMuted),
      ],
      if (_game.newRecord) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: kInk,
            borderRadius: BorderRadius.circular(14),
          ),
          child: gameLabel(tr('★ NEW HIGH SCORE! ★', '★ REKOR BARU! ★'), 16, color: kSun),
        ),
      ],
      if (_game.overTime > 0.7) ...[
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            ChunkyButton(
              onPressed: _openHowToPlay,
              icon: Icons.replay_rounded,
              fontSize: 19,
              label: tr('RUN AGAIN', 'MAIN LAGI'),
            ),
            ChunkyButton(
              onPressed: _backToTitle,
              color: Colors.white,
              textColor: kBrown,
              fontSize: 17,
              icon: Icons.home_rounded,
              label: tr('TITLE', 'MENU'),
            ),
            if (CloudSave.available)
              ChunkyButton(
                onPressed: _openLeaderboard,
                color: kSun,
                textColor: kBrown,
                fontSize: 17,
                icon: Icons.emoji_events_rounded,
                label: tr('RANKS', 'PERINGKAT'),
              ),
            if (!kIsWeb)
              ChunkyButton(
                onPressed: _exitGame,
                color: Colors.white,
                textColor: kBrown,
                fontSize: 17,
                icon: Icons.exit_to_app_rounded,
                label: tr('EXIT', 'KELUAR'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        gameLabel(
            ctl(tr('Space = run again  •  Esc = title', 'Spasi = main lagi  •  Esc = menu'),
                tr('Phone Back button = title', 'Tombol Kembali = menu')),
            13,
            color: kMuted),
      ],
    ]);
  }

  Widget _statTile(String label, String value, IconData icon, {bool highlight = false}) {
    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF1B8) : kCreamDeep,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: highlight ? const Color(0xFFE6B830) : const Color(0xFFE8C79C), width: 2),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: kAccent),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    fontFamily: kGameFont,
                    color: kInk,
                    fontSize: 24,
                    fontFeatures: _tabular)),
          ),
          Text(label,
              style: const TextStyle(
                  color: kMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
        ],
      ),
    );
  }
}
