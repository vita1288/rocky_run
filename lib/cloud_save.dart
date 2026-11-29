/// Optional Google sign-in (Firebase) that keeps the best score in the cloud,
/// so it follows the player to a new phone or to the website.
///
/// Works on Android and the web. Until Firebase is set up
/// (tools\setup_firebase.ps1 replaces lib/firebase_options.dart), [available]
/// stays false and the game simply hides every sign-in button.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_options.dart';
import 'web_install.dart';

/// One row of the leaderboard.
class LeaderEntry {
  const LeaderEntry(this.uid, this.name, this.score);
  final String uid;
  final String name;
  final int score;
}

class CloudSave {
  CloudSave._();

  /// True once Firebase started successfully on a supported platform.
  static bool available = false;

  static Future<void> init() async {
    final supported = kIsWeb || defaultTargetPlatform == TargetPlatform.android;
    if (!supported) return;
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      // Wait (briefly) until a sign-in from an earlier visit is restored.
      await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      available = true;
    } catch (e) {
      debugPrint('Cloud save off: $e');
    }
  }

  static User? get user => available ? FirebaseAuth.instance.currentUser : null;

  /// Short name for the UI: first name, or the email if there is no name.
  static String get displayName {
    final u = user;
    if (u == null) return '';
    final name = (u.displayName ?? '').trim();
    if (name.isNotEmpty) return name.split(' ').first;
    return u.email ?? '';
  }

  /// "Web client" OAuth ID of the Firebase project: Android's native Google
  /// sign-in uses it to issue the ID token that Firebase accepts.
  static const _webClientId =
      '923308754868-9n4478mhcmlpng6qgipqh1c74jafj9ut.apps.googleusercontent.com';
  static bool _googleReady = false;

  static Future<void> _initGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
    _googleReady = true;
  }

  /// Android: the system Google account picker (no browser tab, so it works
  /// on phones whose browser keeps storage separate). Null if cancelled.
  static Future<UserCredential?> _nativeGoogleCredential({User? reauth}) async {
    await _initGoogle();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw StateError('Google returned no ID token');
    final cred = GoogleAuthProvider.credential(idToken: idToken);
    if (reauth != null) return reauth.reauthenticateWithCredential(cred);
    final result = await FirebaseAuth.instance.signInWithCredential(cred);
    // The ID token doesn't always carry the name: take it from the picked
    // Google account so the game and leaderboard show the real name.
    final user = result.user;
    final googleName = account.displayName;
    if (user != null && (user.displayName ?? '').trim().isEmpty &&
        googleName != null && googleName.trim().isNotEmpty) {
      try {
        await user.updateDisplayName(googleName);
        await user.reload();
      } catch (_) {}
    }
    return result;
  }

  static GoogleAuthProvider get _provider =>
      GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});

  /// Opens Google sign-in. Returns null if the player closes it, or when
  /// the page goes to Google (redirect) and comes back signed in.
  static Future<User?> signIn() async {
    if (!available) return null;
    final auth = FirebaseAuth.instance;
    if (!kIsWeb) return (await _nativeGoogleCredential())?.user;
    // Phones and home-screen apps: a full-page redirect is the reliable way
    // (pop-ups are blocked there). The game reloads signed in.
    final mobile = installPlatform() != 'desktop' || installIsStandalone();
    if (mobile) {
      await auth.signInWithRedirect(_provider);
      return null;
    }
    try {
      return (await auth.signInWithPopup(_provider)).user;
    } on FirebaseAuthException catch (e) {
      const fallback = {
        'popup-blocked',
        'operation-not-supported-in-this-environment',
        'web-storage-unsupported',
        'internal-error',
      };
      if (!fallback.contains(e.code)) rethrow;
      await auth.signInWithRedirect(_provider);
      return null;
    }
  }

  static Future<void> signOut() async {
    if (!available) return;
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb) {
      // also forget the picked Google account, so "Switch account" asks again
      try {
        await _initGoogle();
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  static DocumentReference<Map<String, dynamic>>? get _doc {
    final u = user;
    if (u == null) return null;
    return FirebaseFirestore.instance.collection('players').doc(u.uid);
  }

  /// Best score saved in the cloud (0 if none yet).
  static Future<int> loadBest() async {
    final d = _doc;
    if (d == null) return 0;
    final snap = await d.get();
    final v = snap.data()?['bestScore'];
    return v is num ? v.toInt() : 0;
  }

  static Future<void> saveBest(int best) async {
    final d = _doc;
    if (d == null) return;
    await d.set({
      'bestScore': best,
      // first name only, shown on the leaderboard
      'name': _leaderName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Updates the leaderboard name if it changed (e.g. saved as "Player"
  /// before the Google name was known).
  static Future<void> refreshName() async {
    final d = _doc;
    if (d == null) return;
    final snap = await d.get();
    if (!snap.exists || snap.data()?['name'] == _leaderName) return;
    await d.set({
      'name': _leaderName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// First name (max 20 letters) for the public leaderboard; never the email.
  static String get _leaderName {
    final name = (user?.displayName ?? '').trim();
    final first = name.isEmpty ? 'Player' : name.split(' ').first;
    return first.length > 20 ? first.substring(0, 20) : first;
  }

  static CollectionReference<Map<String, dynamic>> get _players =>
      FirebaseFirestore.instance.collection('players');

  /// Top [limit] best scores, highest first.
  static Future<List<LeaderEntry>> topPlayers({int limit = 20}) async {
    if (!available) return const [];
    final q = await _players
        .where('bestScore', isGreaterThan: 0)
        .orderBy('bestScore', descending: true)
        .limit(limit)
        .get();
    return [
      for (final d in q.docs)
        LeaderEntry(
          d.id,
          (d.data()['name'] as String?) ?? 'Player',
          (d.data()['bestScore'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  /// The signed-in player's rank (1 = top), or null if unknown / no score.
  static Future<int?> myRank(int myBest) async {
    if (user == null || myBest <= 0) return null;
    final agg = await _players.where('bestScore', isGreaterThan: myBest).count().get();
    return (agg.count ?? 0) + 1;
  }

  /// Deletes the saved progress and the account itself.
  /// Google may ask the player to sign in once more to confirm.
  static Future<void> deleteAccount() async {
    final u = user;
    if (u == null) return;
    await _doc?.delete();
    try {
      await u.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      if (kIsWeb) {
        await u.reauthenticateWithPopup(_provider);
      } else {
        if (await _nativeGoogleCredential(reauth: u) == null) return;
      }
      await u.delete();
    }
  }
}
