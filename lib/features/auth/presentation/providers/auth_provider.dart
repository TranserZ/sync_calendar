import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

// 웹 OAuth 클라이언트 ID (google-services.json client_type:3)
const _webClientId =
    '910194844760-2j5djf9bi7ot1e7kg7andfrmja2qffsb.apps.googleusercontent.com';

/// Stores an invite code entered on the login screen before authentication.
/// Phase 3 will consume this in CalendarScreen to auto-navigate to RoomJoinScreen.
class PendingRoomCodeNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? code) => state = code;
  void clear() => state = null;
}

final pendingRoomCodeProvider =
    NotifierProvider<PendingRoomCodeNotifier, String?>(PendingRoomCodeNotifier.new);

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).value;
});

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? _webClientId : null,
  );

  Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      // 웹: signInWithPopup 방식
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile');
      return _auth.signInWithPopup(provider);
    }

    // 모바일: 기존 방식
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb) await _googleSignIn.signOut();
  }

  User? get currentUser => _auth.currentUser;
}
