import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../strings.dart';
import '../ui/art_icon.dart';
import '../ui/style.dart';

/// Full-screen How to Play page.
/// Pops `true` when the player taps LET'S RUN! (start a run),
/// `false` when they exit with ✕ / BACK / Esc / the phone's Back button.
class HowToPlayPage extends StatefulWidget {
  const HowToPlayPage({super.key});

  @override
  State<HowToPlayPage> createState() => _HowToPlayPageState();
}

class _HowToPlayPageState extends State<HowToPlayPage>
    with SingleTickerProviderStateMixin {
  // Long-running clock that animates the little Rocky / bone icons.
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(minutes: 10))
        ..forward();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _run() => Navigator.of(context).pop(true);
  void _exit() => Navigator.of(context).pop(false);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter) {
      _run();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyH) {
      _exit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  List<_Rule> _rules(double t) => [
        _Rule(ArtIcon(ArtKind.poodle, t), tr('Run!', 'Lari!'),
            tr('Rocky runs on his own and gets faster over time.',
                'Rocky berlari sendiri dan makin cepat seiring waktu.')),
        _Rule(const Icon(Icons.touch_app, size: 34, color: kAccent), tr('Jump', 'Lompat'),
            ctl(
                tr('Tap the screen, or press Space / ↑ / W.',
                    'Ketuk layar, atau tekan Spasi / ↑ / W.'),
                tr('Tap anywhere on the screen.', 'Ketuk di mana saja pada layar.'))),
        _Rule(const Icon(Icons.keyboard_double_arrow_up, size: 34, color: kAccent),
            tr('Double jump', 'Lompat ganda'),
            tr('Tap again while Rocky is in the air.',
                'Ketuk lagi saat Rocky masih di udara.')),
        _Rule(const Icon(Icons.height, size: 34, color: kAccent),
            tr('High or low', 'Tinggi atau rendah'),
            tr('Hold for a high jump, quick tap for a short hop.',
                'Tahan untuk lompat tinggi, ketuk cepat untuk lompat pendek.')),
        _Rule(ArtIcon(ArtKind.rock, t), tr('Dodge the obstacles', 'Hindari rintangan'),
            tr('Rocks, hydrants, bath buckets, sleeping cats and food bowls. You have 3 hearts; each bump costs one.',
                'Batu, hidran, ember mandi, kucing tidur dan mangkuk makan. Kamu punya 3 nyawa; tiap menabrak berkurang satu.')),
        _Rule(ArtIcon(ArtKind.bird, t), tr('Watch the birds', 'Awas burung'),
            tr('From 1200 points birds fly at head height. Stay on the ground to run under them, or double jump over.',
                'Mulai 1200 poin burung terbang setinggi kepala. Tetap di tanah untuk lewat di bawahnya, atau lompat ganda.')),
        _Rule(ArtIcon(ArtKind.bone, t), tr('Grab bones & combos', 'Ambil tulang & kombo'),
            tr('+25 each. 10 in a row = x2 points, 20 in a row = x3. Missing one or a bump resets the combo.',
                '+25 per tulang. 10 berturut-turut = poin x2, 20 = x3. Terlewat atau tertabrak, kombo mulai lagi.')),
        _Rule(ArtIcon(ArtKind.shield, t), tr('Shield', 'Perisai'),
            tr('6 seconds of safety: rocks and birds just burst (+10 each).',
                '6 detik aman: batu dan burung langsung pecah (+10 per pecah).')),
        _Rule(ArtIcon(ArtKind.magnet, t), tr('Bone magnet', 'Magnet tulang'),
            tr('For 8 seconds, nearby bones fly straight to Rocky.',
                'Selama 8 detik, tulang di dekat Rocky terbang ke arahnya.')),
        _Rule(ArtIcon(ArtKind.heart, t), tr('Extra heart', 'Nyawa tambahan'),
            tr('Gives back a lost heart (or +100 points when all 3 are full).',
                'Mengembalikan 1 nyawa (atau +100 poin kalau nyawa masih penuh).')),
        _Rule(const Icon(Icons.landscape, size: 34, color: kAccent),
            tr('New worlds', 'Dunia baru'),
            tr('Every 1500 points: Sunny Meadow, Autumn Woods, Sunset Valley, Starry Night.',
                'Tiap 1500 poin: Padang Cerah, Hutan Musim Gugur, Lembah Senja, Malam Berbintang.')),
        _Rule(const Icon(Icons.local_fire_department, size: 34, color: Color(0xFFFF6A3D)),
            tr('Hard mode at 10,000', 'Mode sulit di 10.000'),
            tr('From 10,000 points the sky turns orange: much faster, more birds, closer rocks and rock combos.',
                'Mulai 10.000 poin langit jadi oranye: jauh lebih cepat, lebih banyak burung, batu lebih rapat dan beruntun.')),
        _Rule(const Icon(Icons.flag_rounded, size: 34, color: kGold),
            tr('Finish line: 999,999', 'Garis finis: 999.999'),
            tr('Reach 999,999 points and you win the run!',
                'Capai 999.999 poin dan kamu menang!')),
        _Rule(const Icon(Icons.leaderboard_rounded, size: 32, color: kAccent),
            tr('Leaderboard', 'Papan peringkat'),
            tr('Sign in with Google (optional) to save your best score and compete with other players.',
                'Masuk dengan Google (opsional) untuk menyimpan skor terbaik dan bersaing dengan pemain lain.')),
        _Rule(const Icon(Icons.pause_circle_outline, size: 34, color: kAccent),
            tr('Pause', 'Jeda'),
            ctl(
                tr('Esc or leaving the game pauses the run. Tap / Space to continue.',
                    'Esc atau keluar dari game menjeda permainan. Ketuk / Spasi untuk lanjut.'),
                tr('Back button or leaving the app pauses the run. Tap to continue.',
                    'Tombol Kembali atau keluar dari aplikasi menjeda permainan. Ketuk untuk lanjut.'))),
        _Rule(const Icon(Icons.settings, size: 32, color: kAccent),
            tr('Sound & language', 'Suara & bahasa'),
            ctl(
                tr('Open ⚙ Settings from the title screen. M = quick mute.',
                    'Buka ⚙ Pengaturan dari layar judul. M = bisu cepat.'),
                tr('Open ⚙ Settings from the title screen. Tap the speaker for a quick mute.',
                    'Buka ⚙ Pengaturan dari layar judul. Ketuk speaker untuk bisu cepat.'))),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kCream, kCreamDeep],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _PawPatternPainter()),
            SafeArea(
              child: Focus(
                autofocus: true,
                onKeyEvent: _onKey,
                child: LayoutBuilder(builder: (context, box) {
                  // Wide screens (PC / tablet landscape) get a centred panel;
                  // phones keep the full-height layout.
                  final wide = box.maxWidth >= 900 && box.maxHeight >= 500;
                  return wide ? _wideLayout() : _phoneLayout(box);
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- phone layout (title on top, rules, buttons at the bottom) ----------

  Widget _phoneLayout(BoxConstraints box) {
    final compact = box.maxHeight < 560;
    final twoCols = box.maxWidth >= 700;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Row(
            children: [
              _closeButton(),
              Expanded(
                child: gameLabel(tr('HOW TO PLAY', 'CARA BERMAIN'), compact ? 24 : 30,
                    color: kAccent, outline: true),
              ),
              const SizedBox(width: 54), // balances the ✕ button
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: twoCols ? 820 : 560),
                child: LayoutBuilder(
                  builder: (context, inner) => _rulesWrap(
                      twoCols ? (inner.maxWidth - 20) / 2 : inner.maxWidth),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, compact ? 6 : 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [_backButton(), _runButton()],
              ),
              SizedBox(height: compact ? 4 : 8),
              _credit(),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- wide layout (one centred panel: Rocky + buttons | rules) ----------

  Widget _wideLayout() {
    return Stack(
      children: [
        Positioned(top: 4, left: 4, child: _closeButton()),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 28, 32, 28),
                decoration: creamPanel(radius: 28, border: 4, base: 8),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // left: Rocky, title, buttons
                      SizedBox(
                        width: 290,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _clock,
                              builder: (context, _) => ArtIcon(
                                  ArtKind.poodle, _clock.value * 600,
                                  size: const Size(230, 190)),
                            ),
                            const SizedBox(height: 10),
                            gameLabel(tr('HOW TO PLAY', 'CARA BERMAIN'), 32,
                                color: kAccent, outline: true),
                            const SizedBox(height: 6),
                            Text(
                              tr('Help Rocky dodge the rocks!',
                                  'Bantu Rocky menghindari batu!'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: kMuted, fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(width: double.infinity, child: _runButton()),
                            const SizedBox(height: 10),
                            SizedBox(width: double.infinity, child: _backButton()),
                            const SizedBox(height: 14),
                            _credit(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 28),
                      Container(width: 2, height: 400, color: const Color(0xFFEAD3B4)),
                      const SizedBox(width: 28),
                      // right: the rules in two columns
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, inner) =>
                              _rulesWrap((inner.maxWidth - 24) / 2, spacing: 24),
                        ),
                      ),
                    ],
                  ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- shared pieces ----------

  Widget _rulesWrap(double colW, {double spacing = 20}) {
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final t = _clock.value * 600; // seconds
        return Wrap(
          spacing: spacing,
          runSpacing: 10,
          children: [for (final r in _rules(t)) _RuleRow(r, width: colW)],
        );
      },
    );
  }

  Widget _closeButton() => Padding(
        padding: const EdgeInsets.all(6),
        child: ChunkyIconButton(
          onPressed: _exit,
          icon: Icons.close_rounded,
          size: 42,
          color: Colors.white,
          tooltip: ctl(tr('Exit (Esc)', 'Keluar (Esc)'), tr('Exit', 'Keluar')),
        ),
      );

  Widget _backButton() => ChunkyButton(
        onPressed: _exit,
        color: Colors.white,
        textColor: kBrown,
        fontSize: 17,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        icon: Icons.arrow_back_rounded,
        label: tr('BACK', 'KEMBALI'),
      );

  Widget _runButton() => ChunkyButton(
        onPressed: _run,
        fontSize: 20,
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 11),
        icon: Icons.pets,
        label: tr("LET'S RUN!", 'AYO LARI!'),
      );

  Widget _credit() => Text(
        tr('Created by Vitashopper', 'Dibuat oleh Vitashopper'),
        style: const TextStyle(
            color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.6),
      );
}

/// Faint paw prints scattered over the background.
class _PawPatternPainter extends CustomPainter {
  const _PawPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x105A2E1C);
    const step = 120.0;
    var row = 0;
    for (double y = 40; y < size.height + step; y += step * 0.75, row++) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (double x = 30 + shift; x < size.width + step; x += step) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(row.isOdd ? 0.35 : -0.3);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 22, height: 18), paint);
        for (final o in const [Offset(-13, -15), Offset(-4, -21), Offset(6, -21), Offset(14, -14)]) {
          canvas.drawOval(Rect.fromCenter(center: o, width: 8, height: 10), paint);
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Rule {
  const _Rule(this.icon, this.title, this.text);
  final Widget icon;
  final String title;
  final String text;
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.rule, {required this.width});
  final _Rule rule;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEAD3B4), width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 50,
              decoration: BoxDecoration(
                color: kCreamDeep,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBrown, width: 2),
              ),
              child: Center(child: rule.icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rule.title,
                      style: const TextStyle(
                          fontFamily: kGameFont, color: kInk, fontSize: 16, letterSpacing: 0.4)),
                  Text(rule.text,
                      style: const TextStyle(
                          color: kMuted, fontSize: 13, fontWeight: FontWeight.w600, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
