import 'package:flutter_test/flutter_test.dart';
import 'package:rocky_run/game.dart';

void main() {
  test('poodle jumps and lands', () {
    final g = RockyRunGame()..start();
    g.jump();
    expect(g.poodle.vy, greaterThan(0));
    for (var i = 0; i < 120; i++) {
      g.rocks.clear();
      g.birds.clear();
      g.update(1 / 60);
    }
    expect(g.poodle.onGround, isTrue);
    expect(g.score, greaterThan(0));
  });

  test('a long run never crashes and passes through every world', () {
    final g = RockyRunGame()..start();
    // An invincible "bot" runs for 6 minutes of game time.
    for (var i = 0; i < 60 * 360; i++) {
      g.lives = RockyRunGame.maxLives;
      if (i % 40 == 0) g.jump();
      if (i % 40 == 20) g.releaseJump();
      g.update(1 / 60);
      expect(g.state, GameState.playing);
    }
    expect(g.score, greaterThan(RockyRunGame.hardModeScore));
    expect(g.zoneIndex, greaterThanOrEqualTo(RockyRunGame.zoneCount));
    expect(g.bonesCollected, greaterThan(0));
    // Lists stay small (old objects are cleaned up).
    expect(g.rocks.length, lessThan(20));
    expect(g.bones.length, lessThan(40));
    expect(g.particles.length, lessThan(400));
  });

  test('a bird at head height misses Rocky while he runs', () {
    final g = RockyRunGame()..start();
    g.rocks.clear();
    final bird = Bird(RockyRunGame.poodleX + 40, 104, 0);
    expect(g.poodleHitbox.overlaps(bird.hitbox(g.groundY)), isFalse);
    g.poodle.y = 60; // mid-jump: now it hits
    expect(g.poodleHitbox.overlaps(bird.hitbox(g.groundY)), isTrue);
  });

  test('shield breaks rocks instead of costing a heart', () {
    final g = RockyRunGame()..start();
    g.update(1 / 60);
    g.shieldTime = RockyRunGame.shieldDuration;
    g.rocks
      ..clear()
      ..add(Rock(RockyRunGame.poodleX + 30, RockKind.big, 1));
    g.update(1 / 60);
    expect(g.lives, RockyRunGame.maxLives);
    expect(g.rocks.where((r) => r.x > -100), isEmpty);
  });

  test('hitting a rock costs a heart and resets the combo', () {
    final g = RockyRunGame()..start();
    g.update(1 / 60);
    g.combo = 12;
    g.rocks
      ..clear()
      ..add(Rock(RockyRunGame.poodleX + 30, RockKind.big, 1));
    g.update(1 / 60);
    expect(g.lives, RockyRunGame.maxLives - 1);
    expect(g.combo, 0);
  });

  test('combo multiplier grows with bones in a row', () {
    final g = RockyRunGame()..start();
    expect(g.comboMultiplier, 1);
    g.combo = 10;
    expect(g.comboMultiplier, 2);
    g.combo = 25;
    expect(g.comboMultiplier, 3);
    g.combo = 80;
    expect(g.comboMultiplier, 3);
  });

  test('magnet pulls a bone in', () {
    final g = RockyRunGame()..start();
    g.update(1 / 60);
    g.rocks.clear();
    g.bones
      ..clear()
      ..add(Bone(g.size.width * 0.6, 40, 0));
    g.magnetTime = RockyRunGame.magnetDuration;
    final before = g.bonesCollected;
    for (var i = 0; i < 60; i++) {
      g.rocks.clear();
      g.birds.clear();
      g.update(1 / 60);
    }
    expect(g.bonesCollected, greaterThan(before));
  });

  test('reaching 999,999 finishes the run as a win', () {
    final g = RockyRunGame()..start();
    var over = false;
    g.onGameOver = () => over = true;
    g.distance = RockyRunGame.maxScore * 12.0;
    g.rocks.clear();
    g.update(1 / 60);
    expect(g.state, GameState.over);
    expect(g.completed, isTrue);
    expect(over, isTrue);
    expect(g.score, RockyRunGame.maxScore);
    expect(g.highScore, RockyRunGame.maxScore);
  });

  test('shield break does not shake the screen', () {
    final g = RockyRunGame()..start();
    g.update(1 / 60);
    g.shieldTime = RockyRunGame.shieldDuration;
    g.rocks
      ..clear()
      ..add(Rock(RockyRunGame.poodleX + 30, RockKind.big, 1));
    final sounds = <String>[];
    g.onSfx = sounds.add;
    g.update(1 / 60);
    expect(g.shake, 0);
    expect(sounds, contains('smash'));
  });

  test('jump height is the same at 30, 60 and 120 fps', () {
    double peak(double fps) {
      final g = RockyRunGame()..start();
      g.jump();
      var top = 0.0;
      for (var t = 0.0; t < 1.0; t += 1 / fps) {
        g.rocks.clear();
        g.birds.clear();
        g.tick(1 / fps);
        if (g.poodle.y > top) top = g.poodle.y;
      }
      return top;
    }
    final p60 = peak(60);
    expect((peak(30) - p60).abs(), lessThan(2));
    expect((peak(120) - p60).abs(), lessThan(2));
  });

  test('a slow frame cannot skip through a rock', () {
    final g = RockyRunGame()..start();
    g.update(1 / 60);
    g.rocks
      ..clear()
      ..add(Rock(RockyRunGame.poodleX + 110, RockKind.small, 1));
    // One very long frame: in a single step the rock would jump from in
    // front of Rocky to behind him without ever touching.
    g.tick(0.5);
    expect(g.lives, RockyRunGame.maxLives - 1);
  });

  test('every world has a name', () {
    for (var z = 0; z < RockyRunGame.zoneCount; z++) {
      expect(RockyRunGame.zoneName(z), isNotEmpty);
    }
  });
}
