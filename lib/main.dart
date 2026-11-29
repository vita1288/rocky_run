import 'dart:io' show exit;
import 'dart:math' show max;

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
  SharedPreferences? _prefs;
  bool _pageOpen = false; // a How to Play / Settings page is on top

  // ---------------- lifecycle ----------------

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    _frame.value++; // redraw the game world only (cheap)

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
                child: CustomPaint(painter: GamePainter(_game, repaint: _frame)),
              ),
              IgnorePointer(child: _scoreBar(playing)),
              if (_paused && playing) Positioned.fill(child: _pausedCard()),
              if (_game.hardModeBanner > 0)
                IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: gameLabel(
                        tr('HARD MODE!', 'MODE SULIT!'), 34,
                        color: const Color(0xFFFF6A3D)),
                  ),
                ),
              if (_game.zoneBanner > 0 && playing)
                IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          gameLabel(tr('NEW WORLD', 'DUNIA BARU'), 15, color: Colors.white),
                          gameLabel(RockyRunGame.zoneName(_game.zoneIndex), 30, color: kGold),
                        ],
                      ),
                    ),
                  ),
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
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!playing) ...[
            IconButton.filledTonal(
              onPressed: _openHowToPlay,
              icon: const Icon(Icons.help_outline),
              tooltip: ctl(tr('How to play (H)', 'Cara bermain (H)'), tr('How to play', 'Cara bermain')),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              onPressed: _openSettings,
              icon: const Icon(Icons.settings),
              tooltip: ctl(tr('Settings (S)', 'Pengaturan (S)'), tr('Settings', 'Pengaturan')),
            ),
            const SizedBox(width: 6),
          ],
          if (playing && !_paused) ...[
            IconButton.filledTonal(
              onPressed: _goBackground,
              icon: const Icon(Icons.pause_rounded),
              tooltip: ctl(tr('Pause (Esc)', 'Jeda (Esc)'), tr('Pause', 'Jeda')),
            ),
            const SizedBox(width: 6),
          ],
          IconButton.filledTonal(
            onPressed: _toggleMute,
            icon: Icon(_audio.muted ? Icons.volume_off : Icons.volume_up),
            tooltip: ctl(tr('Mute (M)', 'Bisukan (M)'), tr('Mute', 'Bisukan')),
          ),
        ],
      ),
    );
  }

  // ---------------- score bar (top-left chips) ----------------

  // Chunky raised chips: light top, darker bottom and a solid "base" shadow.
  static const _chip = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xD9533026), Color(0xD92B1712)],
    ),
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(BorderSide(color: Color(0x59FFFFFF), width: 1.5)),
    boxShadow: [
      BoxShadow(color: Color(0x99180C08), offset: Offset(0, 4)),
      BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 6)),
    ],
  );
  static const _tabular = [FontFeature.tabularFigures()];

  Widget _scoreBar(bool playing) {
    return SafeArea(
      child: Padding(
        // leave room for the corner buttons (1 while playing, 3 otherwise)
        padding: EdgeInsets.fromLTRB(12, 10, playing ? 116 : 160, 0),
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
      padding: const EdgeInsets.fromLTRB(12, 6, 14, 7),
      decoration: _chip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.star_rounded, size: 14, color: kGold),
            const SizedBox(width: 4),
            Text(tr('SCORE', 'SKOR'),
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4)),
          ]),
          Text('${_game.score}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: _tabular)),
          // Best updates live once the current run beats it.
          Text('${tr('BEST', 'TERBAIK')} ${max(_game.highScore, _game.score)}',
              style: const TextStyle(
                  color: kPeach,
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
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  fontFeatures: _tabular)),
          if (_game.comboMultiplier > 1) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: kGold,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('x${_game.comboMultiplier}',
                  style: const TextStyle(
                      color: kInk, fontSize: 14, fontWeight: FontWeight.w900)),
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
                backgroundColor: Colors.white24,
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
                color: i < _game.lives ? const Color(0xFFFF5A6E) : Colors.white38,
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
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE6512B20), Color(0xE62B1712)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: kAccent, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0xFFA8492C), offset: Offset(0, 6)),
            BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 12)),
          ],
        ),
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
        color: const Color(0x66000000),
        child: _card(children: [
          gameLabel(tr('PAUSED', 'JEDA'), 34, color: kPeach),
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
              color: Colors.white70),
        ]),
      ),
    );
  }

  Widget _titleCard() {
    return _card(children: [
      FittedBox(
          fit: BoxFit.scaleDown, child: gameLabel('ROCKY RUN', 40, color: kPeach)),
      const SizedBox(height: 8),
      gameLabel(
          tr('Help Rocky the red toy poodle dodge the rocks!',
              'Bantu Rocky si toy poodle merah menghindari batu!'),
          16),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _openHowToPlay,
        style: bigPlayButton,
        icon: const Icon(Icons.play_arrow_rounded, size: 30),
        label: Text(tr('PLAY', 'MAIN')),
      ),
      if (!isTouchDevice) ...[
        const SizedBox(height: 6),
        gameLabel(tr('or press Space', 'atau tekan Spasi'), 13, color: Colors.white70),
      ],
      const SizedBox(height: 10),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _openHowToPlay,
            style: outlinedOnDark,
            icon: const Icon(Icons.help_outline, size: 18),
            label: Text(tr('How to Play', 'Cara Bermain')),
          ),
          OutlinedButton.icon(
            onPressed: _openSettings,
            style: outlinedOnDark,
            icon: const Icon(Icons.settings, size: 18),
            label: Text(tr('Settings', 'Pengaturan')),
          ),
          if (CloudSave.available)
            OutlinedButton.icon(
              onPressed: _openLeaderboard,
              style: outlinedOnDark,
              icon: const Icon(Icons.leaderboard_rounded, size: 18),
              label: Text(tr('Leaderboard', 'Peringkat')),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: const Icon(Icons.cloud_upload_outlined, size: 20),
            label: Text(tr('Save progress with Google', 'Simpan progres dengan Google')),
          )
        else ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_done, color: Color(0xFF7FD8FF), size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${tr('Progress saved', 'Progres tersimpan')} · ${CloudSave.displayName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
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
                style: TextButton.styleFrom(foregroundColor: kPeach),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(tr('Switch account', 'Ganti akun')),
              ),
              TextButton.icon(
                onPressed: _signOut,
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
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
          style: TextButton.styleFrom(foregroundColor: kGold),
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
            ? gameLabel(tr('YOU WIN! RUN COMPLETE', 'KAMU MENANG! TAMAT'), 30, color: kGold)
            : gameLabel(tr('OUCH! GAME OVER', 'ADUH! KALAH'), 30, color: kPeach),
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
            color: Colors.white70),
      ],
      if (_game.newRecord) ...[
        const SizedBox(height: 8),
        gameLabel(tr('★ NEW HIGH SCORE! ★', '★ REKOR BARU! ★'), 16, color: kGold),
      ],
      if (_game.overTime > 0.7) ...[
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _openHowToPlay,
              style: accentFilled,
              icon: const Icon(Icons.replay),
              label: Text(tr('RUN AGAIN', 'MAIN LAGI')),
            ),
            OutlinedButton.icon(
              onPressed: _backToTitle,
              style: outlinedOnDark,
              icon: const Icon(Icons.home),
              label: Text(tr('TITLE', 'MENU')),
            ),
            if (CloudSave.available)
              OutlinedButton.icon(
                onPressed: _openLeaderboard,
                style: outlinedOnDark,
                icon: const Icon(Icons.leaderboard_rounded),
                label: Text(tr('RANKS', 'PERINGKAT')),
              ),
            if (!kIsWeb)
              OutlinedButton.icon(
                onPressed: _exitGame,
                style: outlinedOnDark,
                icon: const Icon(Icons.exit_to_app),
                label: Text(tr('EXIT', 'KELUAR')),
              ),
          ],
        ),
        const SizedBox(height: 8),
        gameLabel(
            ctl(tr('Space = run again  •  Esc = title', 'Spasi = main lagi  •  Esc = menu'),
                tr('Phone Back button = title', 'Tombol Kembali = menu')),
            13,
            color: Colors.white70),
      ],
    ]);
  }

  Widget _statTile(String label, String value, IconData icon, {bool highlight = false}) {
    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? const Color(0x33FFE066) : const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: highlight ? kGold : const Color(0x33FFFFFF)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: kPeach),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontFeatures: _tabular)),
          ),
          Text(label,
              style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
        ],
      ),
    );
  }
}
