import '../../../core/services/firebase_service.dart';

class AuthController {
  Future<void> handleAuth({
    required String email,
    required String password,
    required bool isLogin,
    required Function(bool) onLoading,
    required Function(String) onError,
  }) async {
    if (email.isEmpty || password.isEmpty) return;
    onLoading(true);
    try {
      if (isLogin) {
        await firebaseService.signIn(email, password);
      } else {
        await firebaseService.signUp(email, password);
      }
    } catch (e) {
      onError(e.toString());
    } finally {
      onLoading(false);
    }
  }
}