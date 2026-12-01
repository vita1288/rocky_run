import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'game.dart';
import 'rocky_sprites.dart';

/// Colours of one world (scenery). Two worlds are blended while the run
/// crosses from one into the next.
class SceneTheme {
  const SceneTheme({
    required this.skyTop,
    required this.skyMid,
    required this.skyLow,
    required this.sun,
    required this.sunY,
    required this.cloud,
    required this.farHills,
    required this.farCap,
    required this.midHills,
    required this.treeLeaf,
    required this.treeLeafDark,
    required this.trunk,
    required this.bush,
    required this.grass,
    required this.grassDark,
    required this.dirt,
    required this.dirtDark,
    required this.pebble,
    required this.flower,
    required this.night,
  });

  final Color skyTop, skyMid, skyLow;
  final Color sun; // sun (day) or moon (night) colour
  final double sunY; // 0 = top of screen, 1 = bottom
  final Color cloud;
  final Color farHills, farCap, midHills;
  final Color treeLeaf, treeLeafDark, trunk, bush;
  final Color grass, grassDark, dirt, dirtDark, pebble, flower;
  final double night; // 0 = day, 1 = night (stars, moon, fireflies)

  static SceneTheme lerp(SceneTheme a, SceneTheme b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return SceneTheme(
      skyTop: c(a.skyTop, b.skyTop),
      skyMid: c(a.skyMid, b.skyMid),
      skyLow: c(a.skyLow, b.skyLow),
      sun: c(a.sun, b.sun),
      sunY: a.sunY + (b.sunY - a.sunY) * t,
      cloud: c(a.cloud, b.cloud),
      farHills: c(a.farHills, b.farHills),
      farCap: c(a.farCap, b.farCap),
      midHills: c(a.midHills, b.midHills),
      treeLeaf: c(a.treeLeaf, b.treeLeaf),
      treeLeafDark: c(a.treeLeafDark, b.treeLeafDark),
      trunk: c(a.trunk, b.trunk),
      bush: c(a.bush, b.bush),
      grass: c(a.grass, b.grass),
      grassDark: c(a.grassDark, b.grassDark),
      dirt: c(a.dirt, b.dirt),
      dirtDark: c(a.dirtDark, b.dirtDark),
      pebble: c(a.pebble, b.pebble),
      flower: c(a.flower, b.flower),
      night: a.night + (b.night - a.night) * t,
    );
  }

  /// Sunny Meadow, Autumn Woods, Sunset Valley, Starry Night.
  static const List<SceneTheme> worlds = [
    SceneTheme(
      skyTop: Color(0xFF5BB6EE), skyMid: Color(0xFFA9DDF6), skyLow: Color(0xFFFFF0CF),
      sun: Color(0xFFFFE066), sunY: 0.17, cloud: Color(0xF2FFFFFF),
      farHills: Color(0xFF9FB6DA), farCap: Color(0xFFF3F7FF), midHills: Color(0xFF86C672),
      treeLeaf: Color(0xFF5DB352), treeLeafDark: Color(0xFF3F8D3E), trunk: Color(0xFF8A5A36),
      bush: Color(0xFF4FA347),
      grass: Color(0xFF74C25A), grassDark: Color(0xFF4E8F3A),
      dirt: Color(0xFFD9A066), dirtDark: Color(0xFFC48A52), pebble: Color(0xFFB98146),
      flower: Color(0xFFFFF27A), night: 0,
    ),
    SceneTheme(
      skyTop: Color(0xFF7DB4E2), skyMid: Color(0xFFCFE2EE), skyLow: Color(0xFFFFE2B5),
      sun: Color(0xFFFFD36B), sunY: 0.22, cloud: Color(0xF2FFF8EE),
      farHills: Color(0xFFB59CC9), farCap: Color(0xFFF4EAF6), midHills: Color(0xFFD7A24F),
      treeLeaf: Color(0xFFE5843C), treeLeafDark: Color(0xFFC4552C), trunk: Color(0xFF7A4A2C),
      bush: Color(0xFFB8642F),
      grass: Color(0xFFB7B24A), grassDark: Color(0xFF8A8634),
      dirt: Color(0xFFCB8F5A), dirtDark: Color(0xFFB27848), pebble: Color(0xFF9C6B3E),
      flower: Color(0xFFFF8A5C), night: 0,
    ),
    SceneTheme(
      skyTop: Color(0xFF5A4B98), skyMid: Color(0xFFE6897B), skyLow: Color(0xFFFFC676),
      sun: Color(0xFFFF9E57), sunY: 0.42, cloud: Color(0xE6FFC6B4),
      farHills: Color(0xFF7B5B8F), farCap: Color(0xFFF6C3AE), midHills: Color(0xFF9A5E6E),
      treeLeaf: Color(0xFF6A4366), treeLeafDark: Color(0xFF4C2F4E), trunk: Color(0xFF3E2638),
      bush: Color(0xFF6E4058),
      grass: Color(0xFF8C9C4C), grassDark: Color(0xFF5F6E37),
      dirt: Color(0xFFC6835A), dirtDark: Color(0xFFA86A48), pebble: Color(0xFF8A5638),
      flower: Color(0xFFFFD27A), night: 0.15,
    ),
    SceneTheme(
      skyTop: Color(0xFF0D1838), skyMid: Color(0xFF213468), skyLow: Color(0xFF41528A),
      sun: Color(0xFFF4F1D8), sunY: 0.18, cloud: Color(0x805A6A9E),
      farHills: Color(0xFF2B3868), farCap: Color(0xFF8D9BC9), midHills: Color(0xFF27466B),
      treeLeaf: Color(0xFF1F4A5C), treeLeafDark: Color(0xFF163646), trunk: Color(0xFF2C2A36),
      bush: Color(0xFF1D3F4E),
      grass: Color(0xFF3F7B5C), grassDark: Color(0xFF2C5A45),
      dirt: Color(0xFF6F5B50), dirtDark: Color(0xFF5A4941), pebble: Color(0xFF4E3F38),
      flower: Color(0xFFB8E0FF), night: 1,
    ),
  ];

  /// Theme for a score: each world lasts [RockyRunGame.zoneLength] points and
  /// fades into the next over its last 12%.
  static SceneTheme forScore(int score) {
    final (a, b, t) = blendFor(score);
    return t == 0 ? worlds[a] : lerp(worlds[a], worlds[b], t);
  }

  /// The two worlds being blended and how far (0 = all [a], 1 = all [b]).
  static (int a, int b, double t) blendFor(int score) {
    const len = RockyRunGame.zoneLength;
    final zone = score ~/ len;
    final f = (score % len) / len;
    final a = zone % worlds.length;
    if (f < 0.88) return (a, a, 0.0);
    final t = (f - 0.88) / 0.12;
    return (a, (a + 1) % worlds.length, t * t * (3 - 2 * t)); // smoothstep
  }
}

/// Pre-drawn images of rocks, bones, birds and power-ups.
/// Drawing their gradients and paths from scratch every frame is slow on
/// iPhone Safari and older Android phones; each one is drawn ONCE into an
/// image (like Rocky's frames) and then just stamped on the screen.
class SpriteCache {
  SpriteCache._();
  static const double _px = 2.5; // image pixels per world unit (sharp on phones)
  static final Map<String, ui.Image> _images = {};
  static final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  static ui.Image _make(Rect bounds, void Function(Canvas) paint) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(_px);
    c.translate(-bounds.left, -bounds.top);
    paint(c);
    final pic = rec.endRecording();
    final img = pic.toImageSync(
        (bounds.width * _px).ceil(), (bounds.height * _px).ceil());
    pic.dispose();
    return img;
  }

  /// Makes the image for [key] now if it doesn't exist yet.
  static void warm(String key, Rect bounds, void Function(Canvas) paint) {
    _images.putIfAbsent(key, () => _make(bounds, paint));
  }

  /// Draws the cached image for [key] with its local [bounds] placed at [at].
  static void draw(Canvas c, String key, Rect bounds, Offset at,
      void Function(Canvas) paint,
      {double rotation = 0, double scale = 1}) {
    final img = _images.putIfAbsent(key, () => _make(bounds, paint));
    c.save();
    c.translate(at.dx, at.dy);
    if (rotation != 0) c.rotate(rotation);
    if (scale != 1) c.scale(scale);
    c.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        bounds,
        _paint);
    c.restore();
  }
}

class GamePainter extends CustomPainter {
  /// [repaint] lets the game redraw every frame without rebuilding widgets.
  GamePainter(this.game, {Listenable? repaint}) : super(repaint: repaint);
  final RockyRunGame game;

  /// Lighter drawing (no speed lines, stars, fireflies, flowers, pebbles or
  /// fading layers). Switched on automatically when a phone can't keep up.
  static bool lite = false;

  // Reused paint objects (fewer allocations per frame on phones).
  static final Paint _fill = Paint();
  static final Paint _shadow = Paint();
  static final Paint _particle = Paint();

  // One sky and one ground gradient per world, made once (remade only when
  // the screen size changes). While a world fades into the next, the next
  // world's gradient is drawn on top with growing opacity, so the change is
  // smooth and no gradient is rebuilt mid-run.
  static final List<Shader?> _skyShaders = List.filled(SceneTheme.worlds.length, null);
  static final List<Shader?> _groundShaders = List.filled(SceneTheme.worlds.length, null);
  static Size? _skySize;
  static Size? _groundSize;
  static int _blendA = 0, _blendB = 0;
  static double _blendT = 0;
  static double _groundY = -1;
  static final Paint _skyPaint = Paint();
  static final Paint _groundPaint = Paint();

  // Each floating "+50" text is laid out once, not every frame.
  static final Expando<TextPainter> _popupText = Expando<TextPainter>();

  // ---- pre-drawn sprites ----
  static const _boneBounds = Rect.fromLTRB(-27, -27, 27, 27);
  static const _birdBounds = Rect.fromLTRB(-26, -28, 27, 14);
  static const _powerBounds = Rect.fromLTRB(-31, -31, 31, 31);
  static const int _birdFrames = 12;
  static const _rockSizes = [
    (34.0, 30.0, 0), (48.0, 44.0, 0), (38.0, 58.0, 0), // small, big, tall
    (36.0, 30.0, 0), (38.0, 26.0, 7), // the two halves of a pair
  ];
  static int _warmIndex = 0;

  /// Pre-draws every sprite a few per call while the run hasn't started,
  /// so nothing is drawn for the first time mid-run (that causes a hitch on
  /// iPhone Safari). Returns true when done.
  static bool warmUpStep({int perCall = 4}) {
    const rockCount = 5 * 8;
    const total = rockCount + _birdFrames + 1 + 3 + 4;
    for (var n = 0; n < perCall && _warmIndex < total; n++, _warmIndex++) {
      final i = _warmIndex;
      if (i < rockCount) {
        final size = _rockSizes[i ~/ 8];
        final seed = i % 8 + size.$3;
        _warmRock(size.$1, size.$2, seed);
      } else if (i < rockCount + _birdFrames) {
        final f = i - rockCount;
        SpriteCache.warm('bird_$f', _birdBounds,
            (k) => drawBird(k, Offset.zero, f * 2 * pi / _birdFrames));
      } else if (i == rockCount + _birdFrames) {
        SpriteCache.warm('bone', _boneBounds, _boneBody);
      } else if (i < rockCount + _birdFrames + 1 + 3) {
        final kind = PowerKind.values[i - rockCount - _birdFrames - 1];
        SpriteCache.warm('pu_${kind.name}', _powerBounds, (k) => _powerBody(k, kind));
      } else {
        // dog-world obstacles: hydrant, bucket, cat, bowl
        final skin = ObstacleSkin.values[i - rockCount - _birdFrames - 3];
        final size = _skinSize(skin);
        SpriteCache.warm('obs_${skin.name}', _obstacleBounds(size.width, size.height),
            (k) => drawObstacle(k, skin, Offset.zero & size));
      }
    }
    return _warmIndex >= total;
  }

  static String _rockKey(double w, double h, int seed) =>
      'rock_${w.round()}x${h.round()}_$seed';
  static Rect _rockBounds(double w, double h) => Rect.fromLTWH(-3, -3, w + 12, h + 6);

  static void _warmRock(double w, double h, int seed) {
    SpriteCache.warm(_rockKey(w, h, seed), _rockBounds(w, h),
        (k) => drawRockShape(k, Rect.fromLTWH(0, 0, w, h), seed));
  }

  @override
  void paint(Canvas canvas, Size screen) {
    final g = game;
    final size = g.size; // draw in world units
    final themeScore = g.state == GameState.ready ? 0 : g.score;
    final th = SceneTheme.forScore(themeScore);
    final blend = SceneTheme.blendFor(themeScore);
    _blendA = blend.$1;
    _blendB = blend.$2;
    _blendT = blend.$3;
    canvas.save();
    canvas.scale(g.viewScale);
    if (g.shake > 0) {
      // smooth wobble (random jumps every frame looked like flicker)
      canvas.translate(sin(g.time * 53) * g.shake * 0.5, cos(g.time * 41) * g.shake * 0.5);
    }
    final gy = g.groundY;
    _sky(canvas, size, th);
    if (!lite && th.night > 0.05) _stars(canvas, size, th, g.time);
    _sunOrMoon(canvas, size, th);
    // The scrolling scenery is drawn from pre-drawn image strips (see
    // [_layer]): a few image draws per frame instead of hundreds of shapes.
    _stripPx = (g.viewScale *
            ui.PlatformDispatcher.instance.views.first.devicePixelRatio)
        .clamp(0.5, 2.0)
        .toDouble();
    _stripsBuilt = 0;
    final ws = g.worldScroll;
    final h = size.height;
    _layer(canvas, 'clouds', size, gy, ws * 0.06, h * 0.10 - 45, h * 0.36 + 45,
        (k, ks, o, t) => _clouds(k, ks, o, t));
    _layer(canvas, 'mountains', size, gy, ws * 0.08, gy * 0.80 - 150, gy + 4,
        (k, ks, o, t) => _mountains(k, ks, o, gy * 0.80, t));
    _layer(canvas, 'hills', size, gy, ws * 0.18, gy * 0.90 - 45, gy + 4,
        (k, ks, o, t) => _hills(k, ks, o, gy * 0.90, 30, 0.009, t.midHills));
    _layer(canvas, 'trees', size, gy, ws * 0.32, gy * 0.955 - 85, gy + 4,
        (k, ks, o, t) => _trees(k, ks, o, gy * 0.955, t));
    _layer(canvas, 'bushes', size, gy, ws * 0.6, gy - 34, gy + 14,
        (k, ks, o, t) => _bushes(k, ks, o, gy, t));
    // Hard mode: a warm orange glow over the scenery.
    final hardFade = g.hardModeFade;
    if (hardFade > 0) {
      canvas.drawRect(Offset.zero & Size(size.width, gy),
          Paint()..color = Color.fromRGBO(255, 106, 61, 0.2 * hardFade));
    }
    _ground(canvas, size, gy, g.worldScroll, th);
    if (!lite && th.night > 0.5) _fireflies(canvas, size, gy, g.time, th.night);
    if (!lite && g.state == GameState.playing) _speedLines(canvas, size, gy, g);

    // shadows first, so every object sits "on" the 2.5D ground
    for (final p in g.powerUps) {
      if (!p.taken) groundShadow(canvas, p.x, gy, 40, p.height);
    }
    for (final b in g.bones) {
      if (!b.taken) groundShadow(canvas, b.x, gy, 30, b.height);
    }
    for (final r in g.rocks) {
      groundShadow(canvas, r.x + r.w / 2 + 4, gy, r.w + 14, 0);
    }
    for (final b in g.birds) {
      groundShadow(canvas, b.x, gy, 34, b.height);
    }

    for (final p in g.powerUps) {
      if (!p.taken) {
        final bob = sin(g.time * 3 + p.x * 0.01) * 6;
        drawPowerUp(canvas, Offset(p.x, gy - p.height - bob), p.kind, g.time);
      }
    }
    for (final b in g.bones) {
      if (!b.taken) _bone(canvas, b, g);
    }
    for (final r in g.rocks) {
      _rock(canvas, r, gy);
    }
    for (final b in g.birds) {
      final flap = (g.time * 14 + b.phase) % (2 * pi);
      final f = (flap / (2 * pi) * _birdFrames).floor() % _birdFrames;
      SpriteCache.draw(canvas, 'bird_$f', _birdBounds, Offset(b.x, gy - b.height),
          (k) => drawBird(k, Offset.zero, f * 2 * pi / _birdFrames));
    }

    // poodle shadow
    final sScale = (1 - (g.poodle.y / 220)).clamp(0.35, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(RockyRunGame.poodleX + 48, gy + 3),
          width: 74 * sScale,
          height: 9 * sScale),
      Paint()..color = const Color(0x33000000),
    );

    // magnet aura
    if (g.magnetTime > 0 && g.state == GameState.playing) {
      final c = g.poodleCenter;
      final pulse = (g.time * 2) % 1.0;
      canvas.drawCircle(
          c,
          40 + pulse * 60,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFFFC94D).withValues(alpha: 0.5 * (1 - pulse)));
    }

    canvas.save();
    canvas.translate(RockyRunGame.poodleX, gy - g.poodle.y);
    canvas.scale(PoodleDrawer.scale);
    // squash on landing, stretch on take-off (cartoon "juice")
    final sq = g.landSquash * g.landSquash;
    final st = g.jumpStretch * g.jumpStretch;
    if (sq > 0 || st > 0) {
      canvas.translate(52, 0);
      canvas.scale(1 + 0.14 * sq - 0.08 * st, 1 - 0.14 * sq + 0.12 * st);
      canvas.translate(-52, 0);
    }
    if (g.state == GameState.playing && !g.poodle.onGround) {
      canvas.translate(50, -40);
      canvas.rotate((-g.poodle.vy * 0.00028).clamp(-0.25, 0.3));
      canvas.translate(-50, 40);
    }
    // Gentle pulse while invincible after losing a heart (a hard on/off
    // blink looked like flicker).
    final flashing = g.invincible > 0;
    if (flashing) {
      final a = 0.55 + 0.35 * cos(g.invincible * 14);
      // bounded to Rocky (a full-screen layer was expensive on phones)
      canvas.saveLayer(const Rect.fromLTWH(-24, -124, 152, 142),
          Paint()..color = Color.fromRGBO(255, 255, 255, a));
    }
    PoodleDrawer.draw(
      canvas,
      phase: g.poodle.runPhase,
      running: g.state == GameState.playing && g.poodle.onGround,
      airborne: g.state == GameState.playing && !g.poodle.onGround,
      dead: g.state == GameState.over,
      idle: g.state == GameState.ready,
      time: g.time,
    );
    if (flashing) canvas.restore();
    canvas.restore();

    // shield bubble (blinks during its last 1.5 s)
    if (g.shieldTime > 0 && g.state == GameState.playing) {
      if (g.shieldTime < 1.5) {
        // about to run out: soft fade pulse instead of blinking
        final a = 0.35 + 0.35 * (1 + cos(g.shieldTime * 12));
        final c = g.poodleCenter;
        canvas.saveLayer(Rect.fromCircle(center: c, radius: 66),
            Paint()..color = Color.fromRGBO(0, 0, 0, a.clamp(0.0, 1.0)));
        _shieldBubble(canvas, c, g.time);
        canvas.restore();
      } else {
        _shieldBubble(canvas, g.poodleCenter, g.time);
      }
    }

    for (final p in g.particles) {
      final a = (p.life / p.maxLife).clamp(0.0, 1.0);
      _particle.color = p.color.withAlpha((a * 255).round());
      canvas.drawCircle(p.pos, p.size * (0.5 + a * 0.5), _particle);
    }
    for (final r in g.rings) {
      final t = 1 - r.life / Ring.maxLife; // 0..1
      _ringPaint
        ..color = r.color.withValues(alpha: (1 - t) * 0.9)
        ..strokeWidth = 6 * (1 - t) + 1;
      canvas.drawCircle(r.center, 14 + (r.maxRadius - 14) * (1 - (1 - t) * (1 - t)), _ringPaint);
    }
    for (final p in g.popups) {
      _popup(canvas, p);
    }
    // collected bones fly up into the bone counter (top-left)
    final target = Offset(150 / g.viewScale, 30 / g.viewScale);
    for (final f in g.flyBones) {
      final t = f.t;
      final ctrl = Offset(f.from.dx + 40, min(f.from.dy, target.dy) - 60);
      final u = 1 - t;
      final pos = f.from * (u * u) + ctrl * (2 * u * t) + target * (t * t);
      SpriteCache.draw(canvas, 'bone', _boneBounds, pos, _boneBody,
          rotation: t * 6, scale: 1 - 0.45 * t);
    }
    // power-up flash
    if (g.flash > 0) {
      _fill.color = Color.fromRGBO(255, 255, 255, 0.35 * g.flash);
      canvas.drawRect(Offset.zero & Size(size.width, size.height + 2000), _fill);
    }
    canvas.restore();
  }

  static final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _linePaint = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.5;

  // ---------------- pre-drawn scenery strips ----------------
  //
  // Each scrolling layer (clouds, mountains, hills, trees, bushes, grass
  // blades, pebble rows) is drawn ONCE into an image strip 1.5 screens wide.
  // Every frame just slides that image; a new strip is drawn only after the
  // layer has scrolled half a screen. During a world change the next world's
  // strip is faded in on top. This removes hundreds of shape draws per frame,
  // which made the game stutter in Chrome / Edge / Opera and on phones.

  static final Map<String, ui.Image> _strips = {};
  static final List<ui.Image> _retired = [];
  static Size? _stripSize;
  static double _stripGy = -1;
  static double _stripPx = 1;
  static double _stripPxUsed = -1;
  static final Paint _stripPaint = Paint()..filterQuality = FilterQuality.low;
  static const double _stripMargin = 220;
  static int _stripsBuilt = 0; // strips drawn in the current frame

  void _layer(Canvas c, String name, Size s, double gy, double off, double top,
      double bottom, void Function(Canvas k, Size ks, double koff, SceneTheme t) draw) {
    if (s != _stripSize || gy != _stripGy || _stripPx != _stripPxUsed) {
      _stripSize = s;
      _stripGy = gy;
      _stripPxUsed = _stripPx;
      _retired.addAll(_strips.values);
      _strips.clear();
    }
    final step = s.width * 0.5;
    final n = (off / step).floor();
    final left = n * step - _stripMargin;
    final stripW = s.width * 1.5 + _stripMargin;
    // keep the image within common GPU texture limits
    final px = min(_stripPx, 8000 / stripW);
    final dst = Rect.fromLTWH(left - off, top, stripW, bottom - top);

    ui.Image build(int world, int idx) {
      final l = idx * step - _stripMargin;
      final rec = ui.PictureRecorder();
      final k = Canvas(rec);
      k.scale(px);
      k.translate(0, -top);
      draw(k, Size(stripW, s.height), l, SceneTheme.worlds[world]);
      final pic = rec.endRecording();
      final img = pic.toImageSync(
          max(1, (stripW * px).ceil()), max(1, ((bottom - top) * px).ceil()));
      pic.dispose();
      _stripsBuilt++;
      return img;
    }

    // strips behind the current one are no longer needed
    void retire(String prefix) {
      for (final k in _strips.keys.where((k) => k.startsWith(prefix)).toList()) {
        if (int.parse(k.substring(prefix.length)) < n) _retired.add(_strips.remove(k)!);
      }
      // Old strips are freed a little later (never while still on screen).
      while (_retired.length > 16) {
        _retired.removeAt(0).dispose();
      }
    }

    void one(int world, double alpha) {
      final prefix = '$name|$world|';
      var img = _strips['$prefix$n'];
      if (img == null) {
        retire(prefix);
        img = build(world, n);
        _strips['$prefix$n'] = img;
      }
      _stripPaint.color = Color.fromRGBO(0, 0, 0, alpha);
      c.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          dst,
          _stripPaint);
      // Draw the next strip ahead of time (at most one per frame), so the
      // switch to it never costs a frame.
      if (_stripsBuilt == 0 && off - n * step > step * 0.4 &&
          !_strips.containsKey('$prefix${n + 1}')) {
        retire(prefix);
        _strips['$prefix${n + 1}'] = build(world, n + 1);
      }
    }

    one(_blendA, 1);
    if (_blendT > 0) one(_blendB, _blendT);
  }

  /// White streaks rushing past at high speed (stronger in hard mode).
  void _speedLines(Canvas c, Size s, double gy, RockyRunGame g) {
    final k = ((g.speed - 650) / 500).clamp(0.0, 1.0);
    if (k <= 0) return;
    final rnd = _Lcg(5);
    for (var i = 0; i < 14; i++) {
      final y = 20 + rnd.next() * (gy - 30);
      final len = 60 + rnd.next() * 120;
      final speed = 1.6 + rnd.next() * 1.2;
      final span = s.width + len + 200;
      final x = s.width + 100 - ((g.worldScroll * speed + rnd.next() * span) % span);
      _linePaint.color = Color.fromRGBO(255, 255, 255, 0.10 + 0.22 * k * rnd.next());
      c.drawLine(Offset(x, y), Offset(x + len * k, y), _linePaint);
    }
  }

  // ---------------- sky ----------------

  void _sky(Canvas c, Size s, SceneTheme th) {
    final rect = Offset.zero & s;
    if (s != _skySize) {
      _skySize = s;
      _skyShaders.fillRange(0, _skyShaders.length, null);
    }
    Shader shader(int w) => _skyShaders[w] ??= LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SceneTheme.worlds[w].skyTop,
            SceneTheme.worlds[w].skyMid,
            SceneTheme.worlds[w].skyLow,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect);
    _skyPaint
      ..shader = shader(_blendA)
      ..color = const Color(0xFFFFFFFF);
    c.drawRect(rect, _skyPaint);
    if (_blendT > 0) {
      _skyPaint
        ..shader = shader(_blendB)
        ..color = Color.fromRGBO(255, 255, 255, _blendT);
      c.drawRect(rect, _skyPaint);
    }
  }

  void _stars(Canvas c, Size s, SceneTheme th, double time) {
    final rnd = _Lcg(7);
    final n = (s.width / 14).round();
    for (var i = 0; i < n; i++) {
      final x = rnd.next() * s.width;
      final y = rnd.next() * s.height * 0.55;
      final tw = 0.55 + 0.45 * sin(time * (1.5 + rnd.next() * 2) + i);
      final r = 0.8 + rnd.next() * 1.4;
      _fill.color = Colors.white.withValues(alpha: (th.night * tw).clamp(0.0, 1.0));
      c.drawCircle(Offset(x, y), r, _fill);
    }
  }

  void _sunOrMoon(Canvas c, Size s, SceneTheme th) {
    final center = Offset(s.width * 0.80, s.height * th.sunY);
    final sun = th.sun;
    // soft glow rings
    _fill.color = sun.withValues(alpha: 0.18);
    c.drawCircle(center, 66, _fill);
    _fill.color = sun.withValues(alpha: 0.35);
    c.drawCircle(center, 46, _fill);
    _fill.color = sun;
    c.drawCircle(center, 32, _fill);
    if (th.night > 0.5) {
      // moon craters
      _fill.color = const Color(0xFFD9D4B8).withValues(alpha: th.night);
      c.drawCircle(center + const Offset(-9, -6), 6, _fill);
      c.drawCircle(center + const Offset(8, 7), 4.5, _fill);
      c.drawCircle(center + const Offset(10, -10), 3, _fill);
    }
  }

  void _clouds(Canvas c, Size s, double off, SceneTheme th) {
    final p = Paint()..color = th.cloud;
    const spacing = 300.0;
    final count = (s.width / spacing).ceil() + 2;
    for (var i = 0; i < count; i++) {
      final idx = (off / spacing).floor() + i;
      final x = idx * spacing - off + (idx * 97 % 120);
      final y = s.height * (0.10 + (idx * 53 % 26) / 100);
      final k = 0.8 + (idx * 31 % 5) * 0.1; // cloud size
      c.drawCircle(Offset(x, y), 18 * k, p);
      c.drawCircle(Offset(x + 20 * k, y - 10 * k), 22 * k, p);
      c.drawCircle(Offset(x + 44 * k, y), 17 * k, p);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 6 * k, y - 2 * k, 64 * k, 18 * k),
              Radius.circular(9 * k)),
          p);
    }
  }

  // ---------------- far mountains, hills, trees ----------------

  /// Pointed mountains with snowy (or lit) caps far in the back.
  void _mountains(Canvas c, Size s, double off, double base, SceneTheme th) {
    const spacing = 210.0;
    final first = (off / spacing).floor() - 1;
    final count = (s.width / spacing).ceil() + 3;
    final body = Path()..moveTo(0, s.height);
    final caps = Path();
    for (var i = 0; i < count; i++) {
      final idx = first + i;
      final x = idx * spacing - off;
      final h = 70 + (idx * 37 % 5) * 18.0; // peak height
      final w = spacing * (0.62 + (idx * 13 % 3) * 0.08);
      final peak = Offset(x + spacing / 2, base - h);
      body
        ..lineTo(peak.dx - w, base)
        ..lineTo(peak.dx, peak.dy)
        ..lineTo(peak.dx + w, base);
      // cap: the top 28% of the mountain, with a zig-zag bottom edge
      final cy = peak.dy + h * 0.28;
      final cw = w * 0.28;
      caps
        ..moveTo(peak.dx, peak.dy)
        ..lineTo(peak.dx + cw, cy)
        ..lineTo(peak.dx + cw * 0.45, cy - 6)
        ..lineTo(peak.dx, cy + 3)
        ..lineTo(peak.dx - cw * 0.45, cy - 6)
        ..lineTo(peak.dx - cw, cy)
        ..close();
    }
    body
      ..lineTo(s.width, s.height)
      ..close();
    _fill.color = th.farHills;
    c.drawPath(body, _fill);
    _fill.color = th.farCap;
    c.drawPath(caps, _fill);
  }

  void _hills(Canvas c, Size s, double off, double base, double amp, double k,
      Color color) {
    final path = Path()..moveTo(0, s.height);
    for (double x = 0; x <= s.width + 8; x += 8) {
      final wx = x + off;
      final y = base -
          amp * (0.6 * sin(wx * k) + 0.4 * sin(wx * k * 2.3 + 1.3)).abs() -
          amp * 0.3 * sin(wx * k * 0.5);
      path.lineTo(x, y);
    }
    path
      ..lineTo(s.width, s.height)
      ..close();
    _fill.color = color;
    c.drawPath(path, _fill);
  }

  /// A row of round and pointy trees standing on a soft hedge.
  void _trees(Canvas c, Size s, double off, double base, SceneTheme th) {
    // hedge line the trees stand on
    _hills(c, s, off, base + 6, 10, 0.02, th.treeLeafDark);
    const spacing = 92.0;
    final first = (off / spacing).floor() - 1;
    final count = (s.width / spacing).ceil() + 3;
    final trunk = Paint()..color = th.trunk;
    final leaf = Paint()..color = th.treeLeaf;
    final leafDark = Paint()..color = th.treeLeafDark;
    for (var i = 0; i < count; i++) {
      final idx = first + i;
      if (idx % 5 == 3) continue; // gaps keep it airy
      final x = idx * spacing - off + (idx * 29 % 30);
      final k = 0.75 + (idx * 7 % 4) * 0.12; // tree size
      c.drawRect(Rect.fromLTWH(x - 3 * k, base - 22 * k, 6 * k, 24 * k), trunk);
      if (idx.isEven) {
        // round tree
        c.drawCircle(Offset(x + 3 * k, base - 30 * k), 17 * k, leafDark);
        c.drawCircle(Offset(x - 2 * k, base - 34 * k), 16 * k, leaf);
        c.drawCircle(Offset(x - 7 * k, base - 39 * k), 5 * k,
            Paint()..color = Colors.white.withValues(alpha: 0.18));
      } else {
        // pine tree
        final t = Path()
          ..moveTo(x, base - 70 * k)
          ..lineTo(x + 16 * k, base - 16 * k)
          ..lineTo(x - 16 * k, base - 16 * k)
          ..close();
        c.drawPath(t, leafDark);
        final t2 = Path()
          ..moveTo(x, base - 70 * k)
          ..lineTo(x + 6 * k, base - 16 * k)
          ..lineTo(x - 16 * k, base - 16 * k)
          ..close();
        c.drawPath(t2, leaf);
      }
    }
  }

  /// Small round bushes right behind the path.
  void _bushes(Canvas c, Size s, double off, double gy, SceneTheme th) {
    const spacing = 170.0;
    final first = (off / spacing).floor() - 1;
    final count = (s.width / spacing).ceil() + 3;
    final p = Paint()..color = th.bush;
    final hi = Paint()..color = Color.lerp(th.bush, Colors.white, 0.18)!;
    for (var i = 0; i < count; i++) {
      final idx = first + i;
      if (idx % 3 == 1) continue;
      final x = idx * spacing - off + (idx * 41 % 60);
      final k = 0.8 + (idx * 11 % 3) * 0.15;
      c.drawCircle(Offset(x, gy - 4), 13 * k, p);
      c.drawCircle(Offset(x + 15 * k, gy - 9 * k), 15 * k, p);
      c.drawCircle(Offset(x + 31 * k, gy - 3), 11 * k, p);
      c.drawCircle(Offset(x + 12 * k, gy - 15 * k), 4 * k, hi);
    }
  }

  // ---------------- ground ----------------

  void _ground(Canvas c, Size s, double gy, double scroll, SceneTheme th) {
    // Extends far below the world so a taller screen (e.g. Safari's address
    // bar hiding mid-run) never shows an empty strip under the ground.
    _fill.color = th.dirt;
    c.drawRect(Rect.fromLTWH(0, gy, s.width, s.height - gy + 2000), _fill);
    // 2.5D depth: the ground darkens towards the viewer (bottom of screen),
    // and soil bands get thicker and further apart, like a perspective floor.
    final depthRect = Rect.fromLTWH(0, gy, s.width, s.height - gy + 4);
    if (s != _groundSize || gy != _groundY) {
      _groundSize = s;
      _groundY = gy;
      _groundShaders.fillRange(0, _groundShaders.length, null);
    }
    Shader ground(int w) {
      final t = SceneTheme.worlds[w];
      return _groundShaders[w] ??= LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [t.dirt, Color.lerp(t.dirt, t.dirtDark, 0.55)!, t.dirtDark],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(depthRect);
    }
    _groundPaint
      ..shader = ground(_blendA)
      ..color = const Color(0xFFFFFFFF);
    c.drawRect(depthRect, _groundPaint);
    if (_blendT > 0) {
      _groundPaint
        ..shader = ground(_blendB)
        ..color = Color.fromRGBO(255, 255, 255, _blendT);
      c.drawRect(depthRect, _groundPaint);
    }
    _fill.color = th.dirtDark;
    final depth = s.height - gy;
    for (final f in const [0.22, 0.45, 0.74]) {
      c.drawRect(Rect.fromLTWH(0, gy + depth * f, s.width, 2 + f * 8), _fill);
    }
    c.drawRect(Rect.fromLTWH(0, s.height, s.width, 2000), _fill);
    // grass band + shadow
    _fill.color = th.grass;
    c.drawRect(Rect.fromLTWH(0, gy, s.width, 12), _fill);
    _fill.color = th.grassDark;
    c.drawRect(Rect.fromLTWH(0, gy + 12, s.width, 3.5), _fill);

    // grass blades + little flowers (one strip, scrolls with the ground)
    _layer(c, 'grass', s, gy, scroll, gy - 14, gy + 5,
        (k, ks, o, t) => _grassDeco(k, ks, o, gy, t));

    if (lite) return; // pebbles are skipped in lite mode

    // pebbles in 4 depth rows: nearer rows are lower, bigger and scroll
    // faster (parallax inside the ground = a sense of depth)
    for (var row = 0; row < 4; row++) {
      final d = row / 3; // 0 = far (top), 1 = near (bottom)
      final y = gy + 18 + depth * 0.78 * d * d;
      final k = 0.7 + d * 0.9; // size
      final sp = 46.0 + row * 14;
      final off = scroll * (0.9 + d * 0.5) + row * 23;
      _layer(c, 'pebbles$row', s, gy, off, y - 2, y + 4 * k + 2,
          (kc, ks, o, t) => _pebbleRow(kc, ks, o, y, k, sp, t));
    }
  }

  void _grassDeco(Canvas c, Size s, double scroll, double gy, SceneTheme th) {
    const bs = 14.0;
    final blades = Path();
    final startB = -(scroll % bs);
    var bi = (scroll / bs).floor();
    for (double x = startB; x < s.width + bs; x += bs, bi++) {
      final h = 5.0 + (bi * 7 % 4) * 2;
      blades
        ..moveTo(x, gy + 2)
        ..lineTo(x + 3, gy - h)
        ..lineTo(x + 6, gy + 2)
        ..close();
    }
    _fill.color = th.grass;
    c.drawPath(blades, _fill);

    const fs = 130.0;
    final startF = -(scroll % fs);
    var fi = (scroll / fs).floor();
    for (double x = startF; x < s.width + fs; x += fs, fi++) {
      if (fi % 3 == 0) continue;
      final fx = x + (fi * 37 % 50);
      _fill.color = th.flower;
      for (var k = 0; k < 4; k++) {
        final a = k * pi / 2;
        c.drawCircle(Offset(fx + cos(a) * 3, gy - 4 + sin(a) * 3), 2.4, _fill);
      }
      _fill.color = const Color(0xFFFFFFFF).withValues(alpha: 0.85);
      c.drawCircle(Offset(fx, gy - 4), 1.6, _fill);
    }
  }

  void _pebbleRow(Canvas c, Size s, double off, double y, double k, double sp,
      SceneTheme th) {
    _fill.color = th.pebble;
    final start = -(off % sp);
    var i = (off / sp).floor();
    for (double x = start; x < s.width + sp; x += sp, i++) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x + (i * 13 % 20), y, (8 + (i % 3) * 4.0) * k, 4 * k),
              Radius.circular(2 * k)),
          _fill);
    }
  }

  /// Soft round shadow on the ground under a floating / standing object.
  /// [height] is how high the object is above the ground.
  static void groundShadow(Canvas c, double x, double gy, double width, double height) {
    final k = (1 - height / 260).clamp(0.3, 1.0);
    _shadow.color = Color.fromRGBO(0, 0, 0, 0.22 * k);
    c.drawOval(
        Rect.fromCenter(center: Offset(x, gy + 3), width: width * k, height: 8 * k),
        _shadow);
  }

  void _fireflies(Canvas c, Size s, double gy, double time, double night) {
    final rnd = _Lcg(99);
    for (var i = 0; i < 14; i++) {
      final bx = rnd.next() * s.width;
      final by = gy - 20 - rnd.next() * gy * 0.35;
      final x = bx + sin(time * 0.7 + i) * 18;
      final y = by + cos(time * 0.9 + i * 1.7) * 10;
      final a = (0.35 + 0.65 * (0.5 + 0.5 * sin(time * 3 + i * 2.1))) * night;
      _fill.color = const Color(0xFFFFF59D).withValues(alpha: a * 0.35);
      c.drawCircle(Offset(x, y), 6, _fill);
      _fill.color = const Color(0xFFFFF59D).withValues(alpha: a);
      c.drawCircle(Offset(x, y), 2, _fill);
    }
  }

  // ---------------- objects ----------------

  void _rock(Canvas c, Rock r, double gy) {
    if (r.skin != ObstacleSkin.rock) {
      SpriteCache.draw(c, 'obs_${r.skin.name}', _obstacleBounds(r.w, r.h),
          Offset(r.x, gy - r.h), (k) => drawObstacle(k, r.skin, Rect.fromLTWH(0, 0, r.w, r.h)));
      return;
    }
    if (r.kind == RockKind.pair) {
      _rockSprite(c, r.x, gy, 36, 30, r.seed);
      _rockSprite(c, r.x + 36, gy, 38, 26, r.seed + 7);
    } else {
      _rockSprite(c, r.x, gy, r.w, r.h, r.seed);
    }
  }

  static void _rockSprite(Canvas c, double x, double gy, double w, double h, int seed) {
    SpriteCache.draw(c, _rockKey(w, h, seed), _rockBounds(w, h), Offset(x, gy - h),
        (k) => drawRockShape(k, Rect.fromLTWH(0, 0, w, h), seed));
  }

  /// Rounded mossy rock filling [b]; also used on the How to Play screen.
  static void drawRockShape(Canvas c, Rect b, int seed) {
    final rnd = Random(seed);
    final path = Path()
      ..addRRect(RRect.fromRectAndCorners(
        b,
        topLeft: Radius.elliptical(b.width * (0.42 + rnd.nextDouble() * 0.12), b.height * 0.75),
        topRight: Radius.elliptical(b.width * (0.36 + rnd.nextDouble() * 0.12), b.height * 0.6),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      ));
    // 3D side face: a darker copy pushed to the right (depth)
    c.drawPath(path.shift(const Offset(6, 0)), Paint()..color = const Color(0xFF4A4F58));
    c.drawPath(path.shift(const Offset(3, 0)), Paint()..color = const Color(0xFF5B616B));
    c.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(b.topLeft, b.bottomRight,
              const [Color(0xFFD5DAE2), Color(0xFF959CA8), Color(0xFF666C78)],
              const [0.0, 0.5, 1.0]));
    c.save();
    c.clipPath(path);
    // soft top-left highlight
    c.drawOval(
        Rect.fromLTWH(b.left + b.width * 0.12, b.top + b.height * 0.12,
            b.width * 0.38, b.height * 0.22),
        Paint()..color = const Color(0x8CFFFFFF));
    // moss tuft
    final moss = Paint()..color = const Color(0xFF7BC86C);
    final mx = b.left + b.width * (0.35 + rnd.nextDouble() * 0.3);
    c.drawOval(Rect.fromCenter(center: Offset(mx, b.top + 2), width: b.width * 0.5, height: 10), moss);
    c.restore();
    c.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5A2E1C) // same brown outline as the UI
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round);
  }

  // ---------------- dog-world obstacles ----------------

  static Size _skinSize(ObstacleSkin skin) => switch (skin) {
        ObstacleSkin.hydrant => const Size(38, 58), // tall
        ObstacleSkin.bucket => const Size(48, 44), // big
        ObstacleSkin.cat => const Size(74, 30), // pair
        ObstacleSkin.bowl => const Size(34, 30), // small
        ObstacleSkin.rock => const Size(34, 30),
      };

  static Rect _obstacleBounds(double w, double h) => Rect.fromLTWH(-6, -8, w + 12, h + 10);

  static final Paint _obsLine = Paint()
    ..color = const Color(0xFF5A2E1C)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static void _shape(Canvas c, Path p, Color fill) {
    c.drawPath(p, Paint()..color = fill);
    c.drawPath(p, _obsLine);
  }

  static Path _rr(double l, double t, double r, double b, double radius) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

  /// Hydrant, bath bucket, sleeping cat or food bowl filling [b] (feet on its
  /// bottom edge). Drawn once into a sprite, like the rocks.
  static void drawObstacle(Canvas c, ObstacleSkin skin, Rect b) {
    c.save();
    c.translate(b.left, b.top);
    final w = b.width, h = b.height;
    switch (skin) {
      case ObstacleSkin.hydrant: {
        final cx = w / 2;
        _shape(c, _rr(cx - 11, h * 0.22, cx + 11, h - 6, 5), const Color(0xFFE9483B));
        _shape(c, _rr(cx - 16, h - 8, cx + 16, h, 3), const Color(0xFFC8352A));
        _shape(
            c,
            Path()
              ..moveTo(cx - 12, h * 0.25)
              ..quadraticBezierTo(cx, -h * 0.02, cx + 12, h * 0.25)
              ..close(),
            const Color(0xFFE9483B));
        _shape(c, _rr(cx - 19, h * 0.42, cx - 10, h * 0.58, 3), const Color(0xFFC8352A));
        _shape(c, _rr(cx + 10, h * 0.42, cx + 19, h * 0.58, 3), const Color(0xFFC8352A));
        c.drawRRect(RRect.fromLTRBR(cx - 7, h * 0.3, cx - 3, h * 0.82, const Radius.circular(2)),
            Paint()..color = const Color(0xFFFF8D7F));
      }
      case ObstacleSkin.bucket:
        for (final o in const [Offset(0.32, 0.16), Offset(0.52, 0.08), Offset(0.7, 0.18)]) {
          _shape(c, Path()..addOval(Rect.fromCircle(center: Offset(w * o.dx, h * o.dy), radius: 5)),
              const Color(0xFFFFFFFF));
        }
        _shape(
            c,
            Path()
              ..moveTo(4, h * 0.34)
              ..lineTo(w - 4, h * 0.34)
              ..lineTo(w - 9, h)
              ..lineTo(9, h)
              ..close(),
            const Color(0xFF4CB7E8));
        _shape(c, _rr(1, h * 0.26, w - 1, h * 0.4, 4), const Color(0xFF7FD0F2));
        c.drawLine(Offset(13, h * 0.5), Offset(15, h * 0.88),
            Paint()
              ..color = const Color(0xFFA9E2F8)
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round);
      case ObstacleSkin.cat: {
        const fur = Color(0xFF9A9A9A);
        // tail curled up behind
        c.drawPath(
            Path()
              ..moveTo(w - 12, h - 2)
              ..quadraticBezierTo(w + 2, h - 2, w - 2, h * 0.35),
            Paint()
              ..color = const Color(0xFF5A2E1C)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.5
              ..strokeCap = StrokeCap.round);
        c.drawPath(
            Path()
              ..moveTo(w - 12, h - 2)
              ..quadraticBezierTo(w + 2, h - 2, w - 2, h * 0.35),
            Paint()
              ..color = fur
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
        _shape(
            c,
            Path()
              ..moveTo(14, h)
              ..quadraticBezierTo(12, h * 0.2, 38, h * 0.22)
              ..quadraticBezierTo(62, h * 0.24, w - 8, h)
              ..close(),
            fur);
        // ears + head (sleeping, facing Rocky)
        _shape(c, Path()..moveTo(5, h * 0.42)..lineTo(4, h * 0.02)..lineTo(13, h * 0.28)..close(), fur);
        _shape(c, Path()..moveTo(17, h * 0.28)..lineTo(25, h * 0.02)..lineTo(25, h * 0.42)..close(), fur);
        _shape(c, Path()..addOval(Rect.fromCircle(center: Offset(15, h * 0.58), radius: h * 0.4)),
            const Color(0xFFA8A8A8));
        final eye = Paint()
          ..color = const Color(0xFF3A1C14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        c.drawArc(Rect.fromCenter(center: Offset(10, h * 0.56), width: 6, height: 4), 0, pi, false, eye);
        c.drawArc(Rect.fromCenter(center: Offset(20, h * 0.56), width: 6, height: 4), 0, pi, false, eye);
      }
      case ObstacleSkin.bowl:
        // kibble mound
        _shape(
            c,
            Path()
              ..moveTo(6, h * 0.5)
              ..quadraticBezierTo(w / 2, h * 0.02, w - 6, h * 0.5)
              ..close(),
            const Color(0xFFC47A3C));
        _shape(
            c,
            Path()
              ..moveTo(1, h * 0.45)
              ..lineTo(w - 1, h * 0.45)
              ..lineTo(w - 6, h)
              ..lineTo(6, h)
              ..close(),
            const Color(0xFFF06BA8));
        c.drawLine(Offset(8, h * 0.66), Offset(w - 8, h * 0.66),
            Paint()
              ..color = const Color(0x99FFFFFF)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
      case ObstacleSkin.rock:
        break;
    }
    c.restore();
  }

  /// Round red bird with flapping wings, flying to the left.
  /// Also used on the How to Play screen. [flap] drives the wing beat.
  static void drawBird(Canvas c, Offset at, double flap) {
    c.save();
    c.translate(at.dx, at.dy);
    final wing = sin(flap);
    const outline = Color(0xFF7A1F2A);
    final stroke = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    // far wing
    final far = Path()
      ..moveTo(2, -4)
      ..quadraticBezierTo(10, -14 - wing * 10, 18, -10 - wing * 14)
      ..quadraticBezierTo(12, -2, 2, -1)
      ..close();
    c.drawPath(far, Paint()..color = const Color(0xFFB8323F));
    // tail
    final tail = Path()
      ..moveTo(14, -2)
      ..lineTo(24, -7)
      ..lineTo(23, 3)
      ..close();
    c.drawPath(tail, Paint()..color = const Color(0xFFC93A47));
    c.drawPath(tail, stroke);
    // body
    final body = Rect.fromCenter(center: Offset.zero, width: 32, height: 22);
    c.drawOval(
        body,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, -11), const Offset(0, 11),
              const [Color(0xFFFF6B75), Color(0xFFD83E4B)]));
    // belly
    c.drawOval(Rect.fromCenter(center: const Offset(-3, 5), width: 18, height: 10),
        Paint()..color = const Color(0xFFFFD9C2));
    c.drawOval(body, stroke);
    // beak
    final beak = Path()
      ..moveTo(-15, -3)
      ..lineTo(-23, 0)
      ..lineTo(-15, 3)
      ..close();
    c.drawPath(beak, Paint()..color = const Color(0xFFFFB627));
    c.drawPath(beak, stroke..strokeWidth = 1.5);
    // eye
    c.drawCircle(const Offset(-8, -4), 3.4, Paint()..color = Colors.white);
    c.drawCircle(const Offset(-9, -4), 2, Paint()..color = const Color(0xFF2A160C));
    // near wing
    final near = Path()
      ..moveTo(-2, -2)
      ..quadraticBezierTo(6, -12 - wing * 12, 16, -8 - wing * 16)
      ..quadraticBezierTo(10, 2, -2, 2)
      ..close();
    c.drawPath(near, Paint()..color = const Color(0xFFFF8A93));
    c.drawPath(near, stroke..strokeWidth = 2);
    c.restore();
  }

  /// Glowing bubble with a heart, shield or magnet inside.
  /// Also used on the How to Play screen and in the score bar.
  static void drawPowerUp(Canvas c, Offset at, PowerKind kind, double time) {
    SpriteCache.draw(c, 'pu_${kind.name}', _powerBounds, at, (k) => _powerBody(k, kind),
        scale: 1 + sin(time * 5) * 0.06);
  }

  static void _powerBody(Canvas c, PowerKind kind) {
    final color = switch (kind) {
      PowerKind.heart => const Color(0xFFFF5A6E),
      PowerKind.shield => const Color(0xFF4FC3F7),
      PowerKind.magnet => const Color(0xFFFFB300),
    };
    // glow
    c.drawCircle(
        Offset.zero,
        30,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 30,
              [color.withValues(alpha: 0.55), color.withValues(alpha: 0)]));
    // bubble: glossy orb, lit from the top-left, darker at the bottom
    c.drawCircle(
        Offset.zero,
        19,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(-6, -7), 26, [
            Colors.white,
            Color.lerp(Colors.white, color, 0.25)!,
            Color.lerp(Colors.white, color, 0.55)!,
          ], const [0.0, 0.6, 1.0]));
    c.drawCircle(
        Offset.zero,
        19,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color);
    drawPowerIcon(c, kind, 1);
    // shine
    c.drawOval(Rect.fromCenter(center: const Offset(-7, -10), width: 9, height: 5),
        Paint()..color = Colors.white.withValues(alpha: 0.9));
  }

  /// The icon alone, centred on the origin, ~22 units tall at [k] = 1.
  static void drawPowerIcon(Canvas c, PowerKind kind, double k) {
    switch (kind) {
      case PowerKind.heart:
        final p = Path()
          ..moveTo(0, 9 * k)
          ..cubicTo(-14 * k, -1 * k, -8 * k, -13 * k, 0, -5 * k)
          ..cubicTo(8 * k, -13 * k, 14 * k, -1 * k, 0, 9 * k)
          ..close();
        c.drawPath(p, Paint()..color = const Color(0xFFFF5A6E));
      case PowerKind.shield:
        final p = Path()
          ..moveTo(0, -11 * k)
          ..lineTo(10 * k, -7 * k)
          ..quadraticBezierTo(10 * k, 6 * k, 0, 11 * k)
          ..quadraticBezierTo(-10 * k, 6 * k, -10 * k, -7 * k)
          ..close();
        c.drawPath(p, Paint()..color = const Color(0xFF29A8E0));
        c.drawPath(
            Path()
              ..moveTo(0, -7 * k)
              ..lineTo(6 * k, -4.5 * k)
              ..quadraticBezierTo(6 * k, 3.5 * k, 0, 7 * k)
              ..close(),
            Paint()..color = const Color(0xFFB3E8FF));
      case PowerKind.magnet:
        final arc = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * k
          ..color = const Color(0xFFE53935);
        c.drawArc(Rect.fromCircle(center: Offset(0, 1 * k), radius: 7 * k), 0, pi,
            false, arc);
        c.drawLine(Offset(-7 * k, 1 * k), Offset(-7 * k, -7 * k), arc);
        c.drawLine(Offset(7 * k, 1 * k), Offset(7 * k, -7 * k), arc);
        final tip = Paint()..color = const Color(0xFFECEFF1);
        c.drawRect(Rect.fromLTWH(-10 * k, -11 * k, 6 * k, 4 * k), tip);
        c.drawRect(Rect.fromLTWH(4 * k, -11 * k, 6 * k, 4 * k), tip);
    }
  }

  void _shieldBubble(Canvas c, Offset center, double time) {
    final r = 58 + sin(time * 6) * 2;
    c.drawCircle(
        center,
        r,
        Paint()
          ..shader = ui.Gradient.radial(center, r, const [
            Color(0x004FC3F7),
            Color(0x334FC3F7),
            Color(0x804FC3F7),
          ], const [
            0.0,
            0.75,
            1.0
          ]));
    c.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xCCB3E8FF));
    c.drawArc(Rect.fromCircle(center: center, radius: r - 8), pi * 1.1, pi * 0.35,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xB3FFFFFF));
  }

  void _popup(Canvas c, Popup p) {
    final a = (p.life / Popup.maxLife).clamp(0.0, 1.0);
    var tp = _popupText[p];
    if (tp == null) {
      tp = TextPainter(
        text: TextSpan(
          text: p.text,
          style: TextStyle(
            color: p.color,
            fontSize: p.size,
            fontWeight: FontWeight.w900,
            shadows: const [
              Shadow(color: Color(0x99000000), offset: Offset(1.5, 1.5), blurRadius: 2),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      _popupText[p] = tp;
    }
    // pop: starts 40% bigger and settles quickly
    final age = Popup.maxLife - p.life;
    final pop = 1 + 0.4 * (1 - (age / 0.18).clamp(0.0, 1.0));
    if (pop > 1.001) {
      c.save();
      c.translate(p.pos.dx, p.pos.dy);
      c.scale(pop);
      c.translate(-p.pos.dx, -p.pos.dy);
    }
    final at = p.pos - Offset(tp.width / 2, tp.height / 2);
    if (a < 0.98 && !lite) {
      // fade out: one small layer for this text only
      c.saveLayer(at & Size(tp.width, tp.height),
          Paint()..color = Color.fromRGBO(0, 0, 0, a));
      tp.paint(c, at);
      c.restore();
    } else {
      tp.paint(c, at);
    }
    if (pop > 1.001) c.restore();
  }

  void _bone(Canvas c, Bone b, RockyRunGame g) {
    final bob = b.magnet ? 0.0 : sin(g.time * 4 + b.phase) * 5;
    drawBone(c, Offset(b.x, g.groundY - b.height - bob), g.time, b.phase);
  }

  /// Glossy white bone centred at [center]; also used on the How to Play screen.
  static void drawBone(Canvas c, Offset center, double time, double phase) {
    SpriteCache.draw(c, 'bone', _boneBounds, center, _boneBody,
        rotation: sin(time * 2 + phase) * 0.25 - 0.35);
    // twinkle
    final tw = (sin(time * 6 + phase) + 1) / 2;
    if (tw > 0.6) {
      final s = (tw - 0.6) * 18;
      final sp = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final at = center + const Offset(12, -12);
      c.drawLine(at - Offset(s, 0), at + Offset(s, 0), sp);
      c.drawLine(at - Offset(0, s), at + Offset(0, s), sp);
    }
  }

  /// Bone with its soft glow, centred on the origin (drawn once into the cache).
  static void _boneBody(Canvas c) {
    c.drawCircle(
        Offset.zero,
        26,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 26,
              const [Color(0x99FFFFFF), Color(0x00FFFFFF)]));
    Path shape(double grow) {
      final p = Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 22 + grow, height: 8 + grow),
            const Radius.circular(4)));
      for (final o in const [Offset(-12, -4.5), Offset(-12, 4.5), Offset(12, -4.5), Offset(12, 4.5)]) {
        p.addOval(Rect.fromCircle(center: o, radius: 5.6 + grow / 2));
      }
      return p;
    }
    c.drawPath(shape(3.2), Paint()..color = const Color(0xFF8C7B5E));
    c.drawPath(
        shape(0),
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, -10), const Offset(0, 10),
              const [Color(0xFFFFFFFF), Color(0xFFF6F0E4), Color(0xFFD8CCB6)],
              const [0.0, 0.5, 1.0]));
    c.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -3.4, 14, 2.4), const Radius.circular(1.2)),
        Paint()..color = const Color(0xD9FFFFFF));
    c.drawCircle(const Offset(-13.5, -6), 1.8, Paint()..color = const Color(0xD9FFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Draws Rocky, a chibi red toy poodle (original design).
/// Origin = bottom-left of the sprite on the ground, negative y is up.
/// Unscaled sprite is ~104 x 97 units; [scale] maps it to screen pixels.
class PoodleDrawer {
  static const double scale = 0.95;

  // Toy poodle palette (sampled from Jovita's reference illustration)
  static const _light = Color(0xFFDCA468);
  static const _base = Color(0xFFC47A3C);
  static const _dark = Color(0xFFA0582A);
  static const _deep = Color(0xFF7A3C18);
  static const _outline = Color(0xFF8A4720);
  static const _muzzle = Color(0xFFD2914F);
  static const _muzzleLight = Color(0xFFE7B57E);
  static const _earLight = Color(0xFFC27433);
  static const _earBase = Color(0xFFA65625);
  static const _earDark = Color(0xFF843E17);
  static const _eye = Color(0xFF2A160C);
  static const _mouth = Color(0xFF5A2412);

  // ---- frame cache --------------------------------------------------------
  // Rocky is ~30 shaded fur shapes. Drawing them every frame is slow on iOS
  // Safari, so each animation frame is drawn ONCE into an image and reused.
  // Running = 16 frames, idle = 24 frames (2.4 s loop), jump + crash = 1 each.

  static const int _runFrames = 16;
  static const int _idleFrames = 24;
  static const double _idleLoop = 2.4; // seconds
  static const double _px = 3; // image pixels per sprite unit (sharp on phones)
  static const Rect _bounds = Rect.fromLTWH(-14, -112, 130, 124);
  static final Map<String, ui.Image> _frames = {};

  /// Pre-renders Rocky's animation frames ahead of time, a few per call, so
  /// no frame is ever created in the middle of a run or a jump (creating one
  /// on the spot causes a visible hitch on iOS Safari). Returns true when done.
  static int _warmIndex = 0;
  static bool warmUpStep({int perCall = 3}) {
    if (RockySprites.ready) return true; // image frames: nothing to pre-draw
    const total = 3 + _runFrames + _idleFrames;
    if (_warmIndex >= total) return true;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (var n = 0; n < perCall && _warmIndex < total; n++, _warmIndex++) {
      final i = _warmIndex;
      if (i < 3) {
        // most urgent first: jump, crash, standing poses
        draw(c, phase: 0, running: false, airborne: i == 0, dead: i == 1,
            idle: false, time: 0);
      } else if (i < 3 + _runFrames) {
        final f = i - 3;
        draw(c, phase: (f + 0.5) * 2 * pi / _runFrames, running: true,
            airborne: false, dead: false, idle: false, time: 0);
      } else {
        final f = i - 3 - _runFrames;
        draw(c, phase: 0, running: false, airborne: false, dead: false,
            idle: true, time: (f + 0.5) * _idleLoop / _idleFrames);
      }
    }
    rec.endRecording().dispose();
    return _warmIndex >= total;
  }

  static void draw(
    Canvas c, {
    required double phase,
    required bool running,
    required bool airborne,
    required bool dead,
    required bool idle,
    required double time,
  }) {
    // Painted image frames (assets/sprites/) replace the drawn Rocky when present.
    if (RockySprites.ready) {
      RockySprites.draw(c,
          phase: phase, running: running, airborne: airborne,
          dead: dead, idle: idle, time: time);
      return;
    }
    late final String key;
    late final void Function(Canvas) paintFrame;
    if (running) {
      final f = ((phase % (2 * pi)) / (2 * pi) * _runFrames).floor() % _runFrames;
      final ph = f * 2 * pi / _runFrames;
      key = 'run$f';
      paintFrame = (k) => _drawPose(k,
          phase: ph, running: true, airborne: false, dead: false,
          bob: -sin(ph).abs() * 3, wag: sin(ph * 2) * 4, blink: false);
    } else if (idle) {
      final f = ((time % _idleLoop) / _idleLoop * _idleFrames).floor() % _idleFrames;
      final t = f * _idleLoop / _idleFrames;
      key = 'idle$f';
      paintFrame = (k) => _drawPose(k,
          phase: 0, running: false, airborne: false, dead: false,
          bob: sin(t * 2 * pi / _idleLoop) * 1.2,
          wag: sin(t * 2 * pi / 0.4) * 4,
          blink: t >= 2.2 && t < 2.34);
    } else {
      key = airborne ? 'air' : (dead ? 'dead' : 'stand');
      paintFrame = (k) => _drawPose(k,
          phase: 0, running: false, airborne: airborne, dead: dead,
          bob: 0, wag: 0, blink: false);
    }

    var img = _frames[key];
    if (img == null) {
      final rec = ui.PictureRecorder();
      final k = Canvas(rec);
      k.scale(_px);
      k.translate(-_bounds.left, -_bounds.top);
      paintFrame(k);
      final pic = rec.endRecording();
      img = pic.toImageSync(
          (_bounds.width * _px).ceil(), (_bounds.height * _px).ceil());
      pic.dispose();
      _frames[key] = img;
    }
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      _bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Rocky with 3D "toy figure" lighting: the flat drawing is lit from the
  /// top-left, shaded towards the bottom-right, with a soft highlight on the
  /// head and darker feet (ambient occlusion). Only drawn into the frame
  /// cache, so it costs nothing per game frame.
  static void _drawPose(
    Canvas c, {
    required double phase,
    required bool running,
    required bool airborne,
    required bool dead,
    required double bob,
    required double wag,
    required bool blink,
  }) {
    c.saveLayer(_bounds, Paint());
    _drawPoseFlat(c,
        phase: phase, running: running, airborne: airborne, dead: dead,
        bob: bob, wag: wag, blink: blink);
    final light = Paint()..blendMode = BlendMode.srcATop;
    // key light top-left -> shadow bottom-right
    c.drawRect(
        _bounds,
        light
          ..shader = ui.Gradient.linear(_bounds.topLeft, _bounds.bottomRight, const [
            Color(0x38FFF1DC),
            Color(0x00FFFFFF),
            Color(0x00000000),
            Color(0x47401808),
          ], const [0.0, 0.38, 0.6, 1.0]));
    // glossy highlight on the head / top knot
    c.drawRect(
        _bounds,
        light
          ..shader = ui.Gradient.radial(const Offset(62, -88), 34,
              const [Color(0x40FFFFFF), Color(0x00FFFFFF)]));
    // ambient occlusion: feet and belly a little darker
    c.drawRect(
        _bounds,
        light
          ..shader = ui.Gradient.linear(const Offset(0, -30), const Offset(0, 4),
              const [Color(0x00000000), Color(0x40301004)]));
    c.restore();
  }

  static void _drawPoseFlat(
    Canvas c, {
    required double phase,
    required bool running,
    required bool airborne,
    required bool dead,
    required double bob,
    required double wag,
    required bool blink,
  }) {
    final sA = running ? sin(phase) : 0.0;
    final sB = running ? sin(phase + pi) : 0.0;
    final lA = running ? max(0.0, cos(phase)) * 4 : 0.0;
    final lB = running ? max(0.0, cos(phase + pi)) * 4 : 0.0;
    final earFlap = airborne ? -6.0 : (running ? sin(phase) * 2 : 0.0);

    // back legs
    _leg(c, 20, airborne ? -10 : sA * 9, lA, false, bob);
    _leg(c, 30, airborne ? -7 : sB * 9, lB, false, bob);

    c.save();
    c.translate(0, bob);
    // tail
    final tail = Path()
      ..moveTo(16, -40)
      ..quadraticBezierTo(8, -46, 7 + wag * 0.3, -54 + wag * 0.5);
    c.drawPath(tail, _stroke(_outline, 7));
    c.drawPath(tail, _stroke(_dark, 5));
    _fluffy(c, 6 + wag * 0.3, -57 + wag * 0.5, 9.5, 9.5, 11);
    // body
    _fluffy(c, 36, -34, 26, 18, 21);
    c.restore();

    // front legs
    _leg(c, 46, airborne ? 11 : sB * 9, lB, true, bob);
    _leg(c, 56, airborne ? 14 : sA * 9, lA, true, bob);

    c.save();
    c.translate(0, bob * 1.2);
    _fluffy(c, 57, -38, 14, 14, 31); // chest

    // far ear (behind the head, right side)
    c.save();
    c.translate(90, -70);
    c.rotate(-earFlap * 0.025);
    c.translate(-90, 70);
    _fluffy(c, 95, -57 + earFlap * 0.3, 10, 13, 73,
        light: _earLight, base: _earBase, dark: _earDark);
    _fluffy(c, 97, -45 + earFlap * 0.5, 9, 10, 74,
        light: _earLight, base: _earBase, dark: _earDark);
    c.restore();

    _fluffy(c, 66, -85, 19, 11, 41); // top knot
    _fluffy(c, 69, -63, 28, 25, 51); // head, 3/4 view facing the player
    _fluffy(c, 82, -51, 12, 9, 61,
        light: _muzzleLight, base: _muzzle, dark: _base); // muzzle

    // eyes (both visible)
    if (dead) {
      final x = _stroke(_eye, 2.3);
      for (final ex in const [71.0, 89.0]) {
        c.drawLine(Offset(ex - 3.5, -69), Offset(ex + 3.5, -62), x);
        c.drawLine(Offset(ex + 3.5, -69), Offset(ex - 3.5, -62), x);
      }
    } else if (blink) {
      for (final ex in const [71.0, 89.0]) {
        c.drawPath(
            Path()
              ..moveTo(ex - 4.5, -64)
              ..quadraticBezierTo(ex, -61, ex + 4.5, -64),
            _stroke(_eye, 2.1));
      }
    } else {
      _drawEye(c, 71, -65.5, 1);
      _drawEye(c, 89, -65.5, 0.85); // far eye, a little narrower
    }

    // nose
    _oval(c, 81.5, -56, 5.4, 4.1, const Color(0xFF3E1F10));
    _oval(c, 80.3, -57.4, 2.1, 1.1, const Color(0x8CFFFFFF));

    // mouth + tongue out
    if (!dead) {
      final mouth = Path()
        ..moveTo(75, -50.5)
        ..quadraticBezierTo(81.5, -42, 88, -50.5)
        ..quadraticBezierTo(81.5, -47.5, 75, -50.5)
        ..close();
      c.drawPath(mouth, Paint()..color = _mouth);
      _oval(c, 81.5, -43.5, 4.4, 6.2, const Color(0xFFE5807C));
      c.drawLine(const Offset(81.5, -47.5), const Offset(81.5, -40),
          _stroke(const Color(0xFFC25F60), 1));
    } else {
      c.drawPath(
          Path()
            ..moveTo(77, -49)
            ..quadraticBezierTo(81.5, -51.5, 86, -49),
          _stroke(_mouth, 1.8));
    }

    // blush
    _oval(c, 64, -54, 4.5, 2.8, const Color(0x4DF0786E));
    _oval(c, 95, -54, 3.2, 2.4, const Color(0x40F0786E));

    // near ear (long, hangs over the left side of the head)
    c.save();
    c.translate(50, -74);
    c.rotate(earFlap * 0.03);
    c.translate(-50, 74);
    _fluffy(c, 46, -58 + earFlap * 0.4, 10, 13, 71,
        light: _earLight, base: _earBase, dark: _earDark);
    _fluffy(c, 45, -46 + earFlap * 0.7, 9.5, 10, 72,
        light: _earLight, base: _earBase, dark: _earDark);
    c.restore();

    c.restore();
  }

  /// Big round brown eye with highlights; [w] narrows it for the far eye.
  static void _drawEye(Canvas c, double x, double y, double w) {
    _oval(c, x, y, 5.6 * w, 6.4, _eye);
    _oval(c, x + 0.3 * w, y + 0.6, 4.4 * w, 5.0, const Color(0xFF6B4027));
    _oval(c, x + 0.3 * w, y + 1.0, 2.6 * w, 3.0, const Color(0xFF24130A));
    c.drawCircle(Offset(x + 1.8 * w, y - 2.4), 2.2, Paint()..color = Colors.white);
    c.drawCircle(Offset(x - 1.6 * w, y + 2.6), 0.9,
        Paint()..color = const Color(0xD9FFFFFF));
  }

  static void _leg(Canvas c, double x, double swing, double lift, bool front,
      double bob) {
    final top = Offset(x, -24 + bob);
    final foot = Offset(x + swing, -7 - lift);
    c.drawLine(top, foot, _stroke(_outline, 12.5));
    c.drawLine(top, foot, _stroke(front ? _base : _dark, 10.5));
    _fluffy(c, foot.dx + 1, foot.dy, 8.5, 7, (x * 7).round(),
        light: front ? _light : _base,
        base: front ? _base : _dark,
        dark: front ? _dark : _deep);
  }

  /// Painted fluffy fur: small scalloped edge, thin soft outline, light from
  /// the top-left and soft fur tufts (light + shadow dabs).
  static void _fluffy(Canvas c, double cx, double cy, double rx, double ry,
      int seed,
      {Color light = _light, Color base = _base, Color dark = _dark}) {
    final r = _Lcg(seed);
    final n = max(10, ((rx + ry) * 0.75).round());
    final br = min(rx, ry) * 0.22 + 1.4;
    final bumps = <List<double>>[];
    for (var i = 0; i < n; i++) {
      final a = i / n * pi * 2 + r.next() * 0.22;
      bumps.add([
        cx + cos(a) * rx * 0.94,
        cy + sin(a) * ry * 0.94,
        br * (0.8 + r.next() * 0.45),
        sin(a),
      ]);
    }
    final outline = Paint()..color = _outline;
    for (final b in bumps) {
      c.drawCircle(Offset(b[0], b[1]), b[2] + 1.0, outline);
    }
    _oval(c, cx, cy, rx * 0.96 + 1.0, ry * 0.96 + 1.0, _outline);
    for (final b in bumps) {
      c.drawCircle(Offset(b[0], b[1]), b[2],
          Paint()..color = Color.lerp(base, dark, max(0.0, b[3]) * 0.7)!);
    }
    c.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 1.92, height: ry * 1.92),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, cy),
          max(rx, ry) * 1.05,
          [light, base, Color.lerp(base, dark, 0.65)!],
          const [0.0, 0.55, 1.0],
          TileMode.clamp,
          null,
          Offset(cx - rx * 0.32, cy - ry * 0.4),
          0,
        ),
    );
    // fur tufts
    final k = (rx * ry / 45).round();
    for (var i = 0; i < k; i++) {
      final a = r.next() * pi * 2;
      final d = sqrt(r.next()) * 0.8;
      final x = cx + cos(a) * rx * d;
      final y = cy + sin(a) * ry * d;
      final rr = 1.8 + r.next() * 1.8;
      final lower = sin(a) * d; // lower half darker, upper half lighter
      c.drawArc(Rect.fromCircle(center: Offset(x, y + rr * 0.35), radius: rr), 0,
          pi, false,
          Paint()
            ..color = Color.fromRGBO(110, 50, 18, 0.10 + 0.14 * max(0.0, lower)));
      c.drawArc(
          Rect.fromCircle(center: Offset(x, y - rr * 0.2), radius: rr * 0.8), pi,
          pi, false,
          Paint()
            ..color =
                Color.fromRGBO(255, 226, 180, 0.10 + 0.16 * max(0.0, -lower)));
    }
  }

  static void _oval(Canvas c, double x, double y, double rx, double ry,
      Color color) {
    c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        Paint()..color = color);
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
}

/// Tiny deterministic RNG so the fur pattern is identical every frame.
class _Lcg {
  _Lcg(int seed) : _s = seed & 0xFFFFFFFF;
  int _s;
  double next() {
    _s = (_s * 1664525 + 1013904223) & 0xFFFFFFFF;
    return _s / 4294967296;
  }
}
