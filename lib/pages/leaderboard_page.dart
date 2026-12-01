import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cloud_save.dart';
import '../strings.dart';
import '../ui/style.dart';

/// Top 20 players by best score, plus the signed-in player's own rank.
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key, required this.myBest, required this.onSignIn});

  final int myBest;
  final Future<bool> Function() onSignIn;

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  List<LeaderEntry>? _top;
  int? _rank;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _top = null;
      _failed = false;
    });
    try {
      final top = await CloudSave.topPlayers();
      final rank = await CloudSave.myRank(widget.myBest);
      if (!mounted) return;
      setState(() {
        _top = top;
        _rank = rank;
      });
    } catch (e) {
      debugPrint('Leaderboard failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _signIn() async {
    if (await widget.onSignIn()) _load();
  }

  void _back() => Navigator.of(context).pop();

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
        child: SafeArea(
          child: Focus(
            autofocus: true,
            onKeyEvent: (node, e) {
              if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
                _back();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                      child: Row(
                        children: [
                          ChunkyIconButton(
                            onPressed: _back,
                            icon: Icons.arrow_back_rounded,
                            size: 42,
                            color: Colors.white,
                            tooltip: tr('Back', 'Kembali'),
                          ),
                          Expanded(
                            child: gameLabel(tr('LEADERBOARD', 'PAPAN PERINGKAT'), 28,
                                color: kSun, outline: true),
                          ),
                          ChunkyIconButton(
                            onPressed: _load,
                            icon: Icons.refresh_rounded,
                            size: 42,
                            color: Colors.white,
                            tooltip: tr('Refresh', 'Muat ulang'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: _body()),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: kMuted, size: 40),
            const SizedBox(height: 8),
            Text(tr('Couldn\'t load the leaderboard.', 'Papan peringkat gagal dimuat.'),
                style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _load,
              style: accentFilled,
              child: Text(tr('Try again', 'Coba lagi')),
            ),
          ],
        ),
      );
    }
    final top = _top;
    if (top == null) {
      return const Center(child: CircularProgressIndicator(color: kAccent));
    }
    if (top.isEmpty) {
      return Center(
        child: Text(tr('No scores yet. Be the first!', 'Belum ada skor. Jadilah yang pertama!'),
            style: const TextStyle(color: kMuted, fontSize: 15, fontWeight: FontWeight.w700)),
      );
    }
    final me = CloudSave.user?.uid;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: top.length,
      itemBuilder: (context, i) => _row(i + 1, top[i], top[i].uid == me),
    );
  }

  Widget _row(int rank, LeaderEntry e, bool isMe) {
    const medals = [Color(0xFFFFD54F), Color(0xFFDDE3E7), Color(0xFFE8A86A)];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFFFFF1B8) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isMe ? kBrown : const Color(0xFFEAD3B4), width: isMe ? 3 : 2),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rank <= 3 ? medals[rank - 1] : kCreamDeep,
              shape: BoxShape.circle,
              border: Border.all(color: kBrown, width: 2.5),
            ),
            child: Text('$rank',
                style: const TextStyle(fontFamily: kGameFont, color: kInk, fontSize: 15)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(isMe ? '${e.name} (${tr('you', 'kamu')})' : e.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: kInk,
                    fontSize: 16,
                    fontWeight: isMe ? FontWeight.w900 : FontWeight.w800)),
          ),
          Text('${e.score}',
              style: const TextStyle(
                  fontFamily: kGameFont,
                  color: kInk,
                  fontSize: 20,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }

  Widget _footer() {
    final signedIn = CloudSave.user != null;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kInk,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBrown, width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFF2A120C), offset: Offset(0, 4))],
      ),
      child: signedIn
          ? Row(
              children: [
                const Icon(Icons.pets, color: kSun),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _rank == null
                        ? tr('Play a run to get on the board!', 'Main dulu untuk masuk papan!')
                        : '${tr('Your rank', 'Peringkatmu')}: #$_rank',
                    style: const TextStyle(
                        fontFamily: kGameFont, color: kCream, fontSize: 16),
                  ),
                ),
                Text('${tr('Best', 'Terbaik')} ${widget.myBest}',
                    style: const TextStyle(color: kPeach, fontWeight: FontWeight.w800)),
              ],
            )
          : Column(
              children: [
                Text(
                    tr('Sign in to put your best score on the board.',
                        'Masuk agar skor terbaikmu tampil di papan.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _signIn,
                  style: accentFilled,
                  icon: const Icon(Icons.login),
                  label: Text(tr('Sign in with Google', 'Masuk dengan Google')),
                ),
              ],
            ),
    );
  }
}
