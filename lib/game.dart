import 'dart:math';
import 'dart:ui';

import 'strings.dart';

enum GameState { ready, playing, over }

enum RockKind { small, big, pair, tall }

/// Floating pick-ups: an extra heart, a shield bubble and a bone magnet.
enum PowerKind { heart, shield, magnet }

/// How an obstacle looks. The hitbox always comes from its [RockKind], so a
/// hydrant jumps exactly like a tall rock, a sleeping cat like a rock pair.
enum ObstacleSkin { rock, hydrant, bucket, cat, bowl }

class Rock {
  Rock(this.x, this.kind, this.seed, {this.skin = ObstacleSkin.rock})
      : w = switch (kind) {
          RockKind.small => 34,
          RockKind.big => 48,
          RockKind.pair => 74,
          RockKind.tall => 38,
        },
        h = switch (kind) {
          RockKind.small => 30,
          RockKind.big => 44,
          RockKind.pair => 30,
          RockKind.tall => 58,
        };

  double x;
  final RockKind kind;
  final int seed;
  final ObstacleSkin skin;
  final double w;
  final double h;

  Rect hitbox(double groundY) =>
      Rect.fromLTWH(x + 5, groundY - h + 5, w - 10, h - 5);
}

/// A little bird flying at head height: stay on the ground to run under it,
/// or double jump over it.
class Bird {
  Bird(this.x, this.height, this.phase);
  double x;
  final double height; // centre, above ground
  final double phase;

  Rect hitbox(double groundY) =>
      Rect.fromCenter(center: Offset(x, groundY - height), width: 34, height: 16);
}

class Bone {
  Bone(this.x, this.height, this.phase);
  double x;
  double height; // above ground (changes while the magnet pulls it)
  final double phase;
  bool taken = false;
  bool magnet = false; // being pulled towards Rocky
}

class PowerUp {
  PowerUp(this.x, this.height, this.kind);
  double x;
  final double height;
  final PowerKind kind;
  bool taken = false;
}

/// Floating "+50" / "SHIELD!" text.
class Popup {
  Popup(this.pos, this.text, this.color, {this.size = 18});
  Offset pos;
  final String text;
  final Color color;
  final double size; // font size (big for combos / power-ups)
  double life = 0.9;
  static const double maxLife = 0.9;
}

/// Expanding shockwave ring (power-up pickup, shield smash).
class Ring {
  Ring(this.center, this.color, {this.maxRadius = 90});
  final Offset center;
  final Color color;
  final double maxRadius;
  double life = 0.45;
  static const double maxLife = 0.45;
}

/// A collected bone flying up into the bone counter.
class FlyBone {
  FlyBone(this.from);
  final Offset from;
  double t = 0; // 0..1
}

class Particle {
  Particle(this.pos, this.vel, this.life, this.color, this.size,
      {this.gravity = 0})
      : maxLife = life;
  Offset pos;
  Offset vel;
  double life;
  final double maxLife;
  final Color color;
  final double size;
  final double gravity;
}

class Poodle {
  double y = 0; // height above ground
  double vy = 0;
  int jumpsUsed = 0;
  double runPhase = 0;
  bool get onGround => y <= 0.001;
}

class RockyRunGame {
  static const double gravity = 2300;
  static const double jumpVelocity = 770;
  static const double doubleJumpVelocity = 650;
  static const double poodleX = 90;
  static const double poodleW = 99; // ~104 units * PoodleDrawer.scale
  static const double poodleH = 92;

  final Random rng = Random();
  Size size = const Size(800, 400); // logical world size
  double viewScale = 1; // screen pixels per world unit (zooms out in portrait)
  GameState state = GameState.ready;
  final Poodle poodle = Poodle();
  final List<Rock> rocks = [];
  final List<Bird> birds = [];
  final List<Bone> bones = [];
  final List<PowerUp> powerUps = [];
  final List<Popup> popups = [];
  final List<Particle> particles = [];
  final List<Ring> rings = [];
  final List<FlyBone> flyBones = [];

  // ---- juice ----
  double landSquash = 0; // 1 right after landing, fades to 0 (squash)
  double jumpStretch = 0; // 1 right after a jump, fades to 0 (stretch)
  double flash = 0; // white screen flash on power-ups, fades to 0

  double speed = 0;
  double distance = 0;
  double playTime = 0;
  double overTime = 0;
  double time = 0;
  double worldScroll = 0;
  double shake = 0;
  double _nextRockIn = 0;
  double _nextBoneIn = 0;
  double _nextPowerIn = 0;
  int bonesCollected = 0;
  int bonusPoints = 0; // bones, smashed rocks
  int highScore = 0;

  /// Hearts: hitting a rock costs one; game over when none are left.
  static const int maxLives = 3;
  int lives = maxLives;

  /// Seconds of post-hit invincibility left (Rocky flashes meanwhile).
  double invincible = 0;
  static const double invincibleTime = 1.6;
  int _lastMilestone = 0;
  bool newRecord = false;

  // ---- power-ups ----
  static const double shieldDuration = 6;
  static const double magnetDuration = 8;
  double shieldTime = 0; // seconds left; rocks and birds break on contact
  double magnetTime = 0; // seconds left; nearby bones fly to Rocky

  // ---- bone combo ----
  /// Bones grabbed in a row without missing one or getting hit.
  int combo = 0;
  int bestCombo = 0;

  /// Bone value multiplier: x2 from 10 in a row, x3 from 20 in a row.
  int get comboMultiplier => min(3, 1 + combo ~/ 10);

  // ---- worlds ----
  /// The scenery changes every [zoneLength] points:
  /// Sunny Meadow → Autumn Woods → Sunset Valley → Starry Night → again.
  static const int zoneLength = 1500;
  static const int zoneCount = 4;
  int get zoneIndex => score ~/ zoneLength;
  int _lastZone = 0;

  /// Seconds left to show the new world's name.
  double zoneBanner = 0;

  /// From this score on the run gets harder: faster, tighter rock gaps,
  /// more tall rocks and back-to-back rock combos.
  static const int hardModeScore = 10000;
  bool get hardMode => score >= hardModeScore;

  /// 0..1: the hard-mode sky tint fades in over 1.5 s instead of popping on.
  double get hardModeFade => hardMode ? min(1.0, _hardTime / 1.5) : 0;
  double _hardTime = 0; // seconds spent in hard mode this run
  bool _hardAnnounced = false;

  /// Birds start showing up from this score.
  static const int birdScore = 1200;

  /// Seconds left to show the "HARD MODE!" banner.
  double hardModeBanner = 0;

  void Function(String sfx)? onSfx;
  void Function()? onGameOver;

  /// The run is complete at this score: Rocky wins.
  static const int maxScore = 999999;

  /// True when the last run ended by reaching [maxScore].
  bool completed = false;

  int get score => min(maxScore, (distance / 12).floor() + bonusPoints);
  // Portrait screens get a thicker ground band so the sky isn't empty.
  double get groundY =>
      size.height * (size.height > size.width * 1.2 ? 0.70 : 0.80);

  Rect get poodleHitbox => Rect.fromLTWH(
        poodleX + 22,
        groundY - poodle.y - poodleH + 18,
        poodleW - 40,
        poodleH - 26,
      );

  Offset get poodleCenter =>
      Offset(poodleX + poodleW / 2, groundY - poodle.y - poodleH / 2);

  static String zoneName(int zone) => switch (zone % zoneCount) {
        0 => tr('SUNNY MEADOW', 'PADANG CERAH'),
        1 => tr('AUTUMN WOODS', 'HUTAN MUSIM GUGUR'),
        2 => tr('SUNSET VALLEY', 'LEMBAH SENJA'),
        _ => tr('STARRY NIGHT', 'MALAM BERBINTANG'),
      };

  void reset() {
    rocks.clear();
    birds.clear();
    bones.clear();
    powerUps.clear();
    popups.clear();
    rings.clear();
    flyBones.clear();
    landSquash = 0;
    jumpStretch = 0;
    flash = 0;
    poodle
      ..y = 0
      ..vy = 0
      ..jumpsUsed = 0;
    speed = 360;
    distance = 0;
    playTime = 0;
    overTime = 0;
    bonesCollected = 0;
    bonusPoints = 0;
    lives = maxLives;
    invincible = 0;
    shieldTime = 0;
    magnetTime = 0;
    combo = 0;
    bestCombo = 0;
    _lastMilestone = 0;
    _lastZone = 0;
    zoneBanner = 0;
    newRecord = false;
    completed = false;
    _hardTime = 0;
    _hardAnnounced = false;
    hardModeBanner = 0;
    _nextRockIn = size.width * 0.6;
    _nextBoneIn = 420;
    _nextPowerIn = 2400;
  }

  void start() {
    reset();
    state = GameState.playing;
  }

  /// Back to the title screen (no rocks, Rocky standing idle).
  void backToTitle() {
    reset();
    particles.clear();
    shake = 0;
    state = GameState.ready;
  }

  void jump() {
    if (state != GameState.playing) return;
    if (poodle.onGround) {
      poodle
        ..vy = jumpVelocity
        ..jumpsUsed = 1;
      jumpStretch = 1;
      onSfx?.call('jump');
      _dust(6);
    } else if (poodle.jumpsUsed < 2) {
      poodle
        ..vy = doubleJumpVelocity
        ..jumpsUsed = 2;
      jumpStretch = 1;
      onSfx?.call('double_jump');
      _sparkle(Offset(poodleX + 30, groundY - poodle.y - 10),
          const Color(0xFFFFFFFF), 10);
    }
  }

  /// Releasing early gives a shorter hop (variable jump height).
  void releaseJump() {
    if (state == GameState.playing && poodle.vy > 320) poodle.vy = 320;
  }

  /// Advances the game by [dt] seconds in small fixed steps (max 1/120 s),
  /// so jumps and collisions behave exactly the same at 30, 60 or 120 fps
  /// (iPhone Safari, slow Android phones, fast screens) and a low frame rate
  /// can never let Rocky pass through a rock.
  void tick(double dt) {
    var left = dt;
    while (left > 1e-6) {
      final step = min(left, 1 / 120);
      update(step);
      left -= step;
    }
  }

  void update(double dt) {
    time += dt;
    _updateParticles(dt);
    _updatePopups(dt);
    _updateEffects(dt);
    shake = max(0, shake - dt * 40);
    invincible = max(0, invincible - dt);

    if (state == GameState.ready) {
      worldScroll += 80 * dt;
      poodle.runPhase += dt * 3;
      return;
    }
    if (state == GameState.over) {
      overTime += dt;
      // let the poodle fall back to the ground
      if (poodle.y > 0) {
        poodle.vy -= gravity * dt;
        poodle.y = max(0, poodle.y + poodle.vy * dt);
      }
      return;
    }

    playTime += dt;
    hardModeBanner = max(0, hardModeBanner - dt);
    zoneBanner = max(0, zoneBanner - dt);
    shieldTime = max(0, shieldTime - dt);
    magnetTime = max(0, magnetTime - dt);
    if (hardMode) {
      if (!_hardAnnounced) {
        _hardAnnounced = true;
        hardModeBanner = 2.5;
        zoneBanner = 0; // HARD MODE! takes the stage
        onSfx?.call('bark');
      }
      // Hard mode: jump to 950 and keep speeding up to 1300.
      _hardTime += dt;
      speed = min(1300, max(950, 360 + playTime * 9) + _hardTime * 9);
    } else {
      speed = min(860, 360 + playTime * 9);
    }
    final dx = speed * dt;
    distance += dx;
    worldScroll += dx;

    // new world reached
    final z = zoneIndex;
    var newZone = false;
    if (z > _lastZone) {
      newZone = true;
      _lastZone = z;
      if (hardModeBanner <= 0) zoneBanner = 2.4;
      onSfx?.call('milestone');
    }

    // poodle physics
    final wasAir = !poodle.onGround;
    poodle.vy -= gravity * dt;
    poodle.y += poodle.vy * dt;
    if (poodle.y <= 0) {
      if (wasAir) {
        _dust(5);
        landSquash = 1;
      }
      poodle
        ..y = 0
        ..vy = 0
        ..jumpsUsed = 0;
    }
    if (poodle.onGround) poodle.runPhase += dt * speed / 26;

    // rocks
    for (final r in rocks) {
      r.x -= dx;
    }
    rocks.removeWhere((r) => r.x + r.w < -60);
    _nextRockIn -= dx;
    if (_nextRockIn <= 0) {
      _spawnObstacle();
    }

    // birds fly a little faster than the ground scrolls
    for (final b in birds) {
      b.x -= dx + (hardMode ? 130 : 50) * dt;
    }
    birds.removeWhere((b) => b.x < -60);

    // bones
    final pc = poodleCenter;
    for (final b in bones) {
      b.x -= dx;
      if (magnetTime > 0 && !b.taken && !b.magnet && b.x < size.width * 0.75 && b.x > poodleX - 20) {
        b.magnet = true;
      }
      if (b.magnet) {
        // fly towards Rocky (stays in world units: height above ground)
        final target = Offset(pc.dx, groundY - pc.dy);
        final cur = Offset(b.x, b.height);
        final d = target - cur;
        final len = d.distance;
        if (len > 1) {
          final step = min(len, 900 * dt);
          b.x += d.dx / len * step;
          b.height += d.dy / len * step;
        }
      }
    }
    // a bone that scrolls past untouched breaks the combo
    for (final b in bones) {
      if (!b.taken && b.x < poodleX - 30) {
        b.taken = true; // removed below
        if (combo > 0) combo = 0;
      }
    }
    bones.removeWhere((b) => b.taken);
    _nextBoneIn -= dx;
    if (_nextBoneIn <= 0) {
      _spawnBones(size.width + 30);
      _nextBoneIn = 650 + rng.nextDouble() * 900;
    }

    // power-ups
    for (final p in powerUps) {
      p.x -= dx;
    }
    powerUps.removeWhere((p) => p.x < -40 || p.taken);
    _nextPowerIn -= dx;
    if (_nextPowerIn <= 0) {
      _spawnPowerUp();
      // Hard mode: power-ups are rarer (they made it too easy).
      _nextPowerIn = (2600 + rng.nextDouble() * 2200) * (hardMode ? 2.2 : 1);
    }

    // collisions
    final hb = poodleHitbox;
    if (shieldTime > 0) {
      // Shield: rocks and birds burst on contact.
      for (final r in rocks) {
        if (hb.overlaps(r.hitbox(groundY))) {
          _smash(Offset(r.x + r.w / 2, groundY - r.h / 2), const Color(0xFF9AA1AC));
          r.x = -9999; // removed next frame
        }
      }
      for (final b in birds) {
        if (hb.overlaps(b.hitbox(groundY))) {
          _smash(Offset(b.x, groundY - b.height), const Color(0xFFE8505B));
          b.x = -9999;
        }
      }
    } else if (invincible <= 0) {
      var hit = false;
      for (final r in rocks) {
        if (hb.overlaps(r.hitbox(groundY))) {
          hit = true;
          break;
        }
      }
      if (!hit) {
        for (final b in birds) {
          if (hb.overlaps(b.hitbox(groundY))) {
            hit = true;
            break;
          }
        }
      }
      if (hit) {
        _takeHit();
        if (state == GameState.over) return;
      }
    }
    for (final b in bones) {
      final bob = b.magnet ? 0.0 : sin(time * 4 + b.phase) * 5;
      final rect = Rect.fromCenter(
          center: Offset(b.x, groundY - b.height - bob), width: 34, height: 20);
      if (!b.taken && hb.inflate(b.magnet ? 10 : 0).overlaps(rect)) {
        b.taken = true;
        bonesCollected++;
        combo++;
        bestCombo = max(bestCombo, combo);
        final pts = 25 * comboMultiplier;
        bonusPoints += pts;
        onSfx?.call('bone');
        _sparkle(rect.center, const Color(0xFFFFFFFF), 10);
        flyBones.add(FlyBone(rect.center));
        popups.add(Popup(rect.center + const Offset(0, -14), '+$pts',
            comboMultiplier > 1 ? const Color(0xFFFFE066) : const Color(0xFFFFFFFF)));
        if (combo == 10 || combo == 20) {
          popups.add(Popup(pc + const Offset(0, -70),
              'COMBO x$comboMultiplier!', const Color(0xFFFFB38F), size: 28));
          rings.add(Ring(pc, const Color(0xFFFFE066), maxRadius: 120));
          onSfx?.call('combo');
        }
      }
    }
    for (final p in powerUps) {
      final bob = sin(time * 3 + p.x * 0.01) * 6;
      final rect = Rect.fromCircle(
          center: Offset(p.x, groundY - p.height - bob), radius: 20);
      if (!p.taken && hb.overlaps(rect)) {
        p.taken = true;
        _collectPower(p.kind, rect.center);
      }
    }

    // all the way to 999,999: the run is complete
    if (score >= maxScore) {
      _finish();
      return;
    }

    // milestone every 500 points
    final m = score ~/ 500;
    if (m > _lastMilestone) {
      _lastMilestone = m;
      if (!newZone) onSfx?.call('milestone');
    }
  }

  // ---------------- spawning ----------------

  /// Next obstacle: usually a rock, sometimes a bird once the run warms up.
  void _spawnObstacle() {
    final birdChance = score < birdScore ? 0.0 : (hardMode ? 0.36 : 0.22);
    if (rng.nextDouble() < birdChance) {
      // Bird at head height: Rocky passes under it while running.
      birds.add(Bird(size.width + 40, 104 + rng.nextDouble() * 10,
          rng.nextDouble() * pi * 2));
      // Leave room after the bird so the next rock is never a trap.
      _nextRockIn = speed * (1.0 + rng.nextDouble() * 0.6) + 140;
      return;
    }
    // Set the gap first: _spawnRock may lengthen it for a rock combo.
    // Hard mode gaps shrink further the longer it lasts (down to ~0.66 s).
    final squeeze = hardMode ? min(1.0, _hardTime / 60) : 0.0;
    _nextRockIn = hardMode
        ? speed * (0.78 - 0.1 * squeeze + rng.nextDouble() * (0.62 - 0.12 * squeeze)) + 70
        : speed * (0.85 + rng.nextDouble() * 0.95) + 90;
    _spawnRock();
  }

  void _spawnRock() {
    final kinds = <RockKind>[RockKind.small, RockKind.small, RockKind.big];
    if (speed > 430) kinds.add(RockKind.pair);
    if (speed > 520) kinds.add(RockKind.tall);
    if (hardMode) kinds.addAll([RockKind.tall, RockKind.big, RockKind.pair]);
    final kind = kinds[rng.nextInt(kinds.length)];
    final rock = Rock(size.width + 20, kind, rng.nextInt(8), skin: _skinFor(kind));
    rocks.add(rock);
    // Sometimes an arc of bones over the rock rewards a clean jump.
    if (rng.nextDouble() < 0.28 && _nextBoneIn > 200) {
      _boneArc(rock.x + rock.w / 2);
      _nextBoneIn += 300;
    }
    // Hard mode combo: a second rock right behind the first (55% chance).
    // Still clearable with one well-timed jump, or a double jump.
    if (hardMode && rng.nextDouble() < 0.55) {
      final second = [RockKind.small, RockKind.big][rng.nextInt(2)];
      rocks.add(Rock(size.width + 20 + speed * 0.42, second, rng.nextInt(8),
          skin: _skinFor(second)));
      _nextRockIn += speed * 0.42;
    }
  }

  /// About 2 in 5 obstacles are dog-world objects instead of rocks; each one
  /// matches the size of the rock kind it replaces.
  ObstacleSkin _skinFor(RockKind kind) {
    if (rng.nextDouble() >= 0.4) return ObstacleSkin.rock;
    return switch (kind) {
      RockKind.small => ObstacleSkin.bowl,
      RockKind.big => ObstacleSkin.bucket,
      RockKind.pair => ObstacleSkin.cat,
      RockKind.tall => ObstacleSkin.hydrant,
    };
  }

  /// Five bones following a jump's curve, centred on [cx].
  void _boneArc(double cx) {
    const heights = [55.0, 105.0, 128.0, 105.0, 55.0];
    for (var i = 0; i < heights.length; i++) {
      bones.add(Bone(cx + (i - 2) * 46, heights[i], i * 0.6));
    }
  }

  /// Bone patterns: a single bone, a row on the ground, or a high row
  /// that needs a double jump.
  void _spawnBones(double x) {
    final roll = rng.nextDouble();
    if (roll < 0.35) {
      bones.add(Bone(x, 30 + rng.nextDouble() * 110, rng.nextDouble() * pi * 2));
    } else if (roll < 0.75) {
      for (var i = 0; i < 5; i++) {
        bones.add(Bone(x + i * 44, 32, i * 0.7));
      }
    } else {
      for (var i = 0; i < 4; i++) {
        bones.add(Bone(x + i * 44, 228 + (i.isOdd ? 8 : 0), i * 0.7));
      }
    }
  }

  void _spawnPowerUp() {
    final kinds = <PowerKind>[PowerKind.shield, PowerKind.magnet, PowerKind.magnet];
    if (lives < maxLives) kinds.add(PowerKind.heart);
    if (lives < maxLives && !hardMode) kinds.add(PowerKind.heart);
    if (hardMode) kinds.addAll([PowerKind.magnet, PowerKind.magnet]);
    final kind = kinds[rng.nextInt(kinds.length)];
    powerUps.add(PowerUp(size.width + 40, 70 + rng.nextDouble() * 50, kind));
  }

  void _collectPower(PowerKind kind, Offset at) {
    onSfx?.call('powerup');
    flash = 1;
    rings.add(Ring(at, switch (kind) {
      PowerKind.heart => const Color(0xFFFF5A6E),
      PowerKind.shield => const Color(0xFF7FD8FF),
      PowerKind.magnet => const Color(0xFFFFC94D),
    }, maxRadius: 130));
    switch (kind) {
      case PowerKind.heart:
        if (lives < maxLives) {
          lives++;
          popups.add(Popup(at, tr('+1 HEART', '+1 NYAWA'), const Color(0xFFFF7A8A), size: 26));
        } else {
          bonusPoints += 100;
          popups.add(Popup(at, '+100', const Color(0xFFFFE066)));
        }
        _sparkle(at, const Color(0xFFFF5A6E), 16);
      case PowerKind.shield:
        shieldTime = shieldDuration;
        popups.add(Popup(at, tr('SHIELD!', 'PERISAI!'), const Color(0xFF7FD8FF), size: 26));
        _sparkle(at, const Color(0xFF7FD8FF), 16);
      case PowerKind.magnet:
        magnetTime = magnetDuration;
        popups.add(Popup(at, tr('MAGNET!', 'MAGNET!'), const Color(0xFFFFC94D), size: 26));
        _sparkle(at, const Color(0xFFFFC94D), 16);
    }
  }

  // ---------------- hits ----------------

  /// Shield break: a reward, so no screen shake (that feels like damage).
  void _smash(Offset at, Color color) {
    bonusPoints += 10;
    onSfx?.call('smash');
    popups.add(Popup(at + const Offset(0, -20), '+10', const Color(0xFF7FD8FF)));
    rings.add(Ring(at, const Color(0xFF7FD8FF), maxRadius: 70));
    // chunky debris flying forward and falling
    for (var i = 0; i < 10; i++) {
      final a = -pi * (0.15 + rng.nextDouble() * 0.7);
      final sp = 220 + rng.nextDouble() * 260;
      particles.add(Particle(at, Offset(cos(a) * sp + 120, sin(a) * sp),
          0.6 + rng.nextDouble() * 0.3, color, 4 + rng.nextDouble() * 4,
          gravity: 1400));
    }
    _sparkle(at, const Color(0xFFFFFFFF), 6);
  }

  void _takeHit() {
    lives--;
    combo = 0;
    if (lives <= 0) {
      lives = 0;
      _die();
      return;
    }
    invincible = hardMode ? 1.0 : invincibleTime;
    shake = 8;
    onSfx?.call('hurt');
    // little bounce so Rocky pops up off the rock
    poodle
      ..vy = 520
      ..jumpsUsed = 1;
    _sparkle(Offset(poodleX + 50, groundY - poodle.y - 40),
        const Color(0xFFFF5A6E), 12);
  }

  void _die() {
    state = GameState.over;
    overTime = 0;
    shake = 14;
    shieldTime = 0;
    magnetTime = 0;
    onSfx?.call('hit');
    if (score > highScore) {
      highScore = score;
      newRecord = true;
    }
    _sparkle(Offset(poodleX + 50, groundY - poodle.y - 40),
        const Color(0xFFBC4A2C), 18);
    onGameOver?.call();
  }

  /// Reached [maxScore]: end the run as a win.
  void _finish() {
    state = GameState.over;
    completed = true;
    overTime = 0;
    shieldTime = 0;
    magnetTime = 0;
    onSfx?.call('combo');
    if (score > highScore) {
      highScore = score;
      newRecord = true;
    }
    final c = poodleCenter;
    _sparkle(c, const Color(0xFFFFE066), 30);
    _sparkle(c, const Color(0xFFFFFFFF), 20);
    onGameOver?.call();
  }

  // ---------------- effects ----------------

  void _dust(int n) {
    for (var i = 0; i < n; i++) {
      particles.add(Particle(
        Offset(poodleX + 20 + rng.nextDouble() * 30, groundY - 2),
        Offset(-60 - rng.nextDouble() * 120, -20 - rng.nextDouble() * 60),
        0.35 + rng.nextDouble() * 0.25,
        const Color(0xFFC8955A),
        3 + rng.nextDouble() * 3,
        gravity: 200,
      ));
    }
  }

  void _sparkle(Offset at, Color color, int n) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * pi * 2;
      final s = 80 + rng.nextDouble() * 160;
      particles.add(Particle(at, Offset(cos(a) * s, sin(a) * s),
          0.4 + rng.nextDouble() * 0.3, color, 2 + rng.nextDouble() * 3,
          gravity: 300));
    }
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.vel = Offset(p.vel.dx, p.vel.dy + p.gravity * dt);
      p.pos += p.vel * dt;
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);
  }

  void _updateEffects(double dt) {
    landSquash = max(0, landSquash - dt * 6);
    jumpStretch = max(0, jumpStretch - dt * 5);
    flash = max(0, flash - dt * 4);
    for (final r in rings) {
      r.life -= dt;
    }
    rings.removeWhere((r) => r.life <= 0);
    for (final f in flyBones) {
      f.t += dt * 2.2; // ~0.45 s to reach the counter
    }
    flyBones.removeWhere((f) => f.t >= 1);
  }

  void _updatePopups(double dt) {
    for (final p in popups) {
      p.pos = p.pos.translate(0, -50 * dt);
      p.life -= dt;
    }
    popups.removeWhere((p) => p.life <= 0);
  }
}
