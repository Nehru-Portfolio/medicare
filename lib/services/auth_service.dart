import 'package:firebase_auth/firebase_auth.dart';

/// Utilizador autenticado (independente do SDK, para facilitar testes).
class AppUser {
  const AppUser({required this.uid, this.email, this.isAnonymous = false});

  final String uid;
  final String? email;

  /// Conta de demonstração (login anónimo).
  final bool isAnonymous;
}

/// Erro de autenticação já traduzido para o utilizador.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Autenticação com Firebase Auth (email/palavra-passe e conta de demonstração).
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_toAppUser);

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<AppUser> register({required String email, required String password}) =>
      _guard(() => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password));

  Future<AppUser> signInAsDemo() => _guard(_auth.signInAnonymously);

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }
  }

  /// Apaga a conta de demonstração ao sair (não fica lixo no projeto).
  Future<void> signOut() async {
    final user = _auth.currentUser;
    if (user != null && user.isAnonymous) {
      try {
        await user.delete();
        return;
      } catch (_) {
        // Se falhar (ex.: sem internet), termina apenas a sessão.
      }
    }
    await _auth.signOut();
  }

  Future<AppUser> _guard(Future<UserCredential> Function() action) async {
    try {
      final credential = await action();
      return _toAppUser(credential.user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }
  }

  static AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(uid: user.uid, email: user.email, isAnonymous: user.isAnonymous);

  static String _message(FirebaseAuthException e) => switch (e.code) {
        'invalid-email' => 'O email não é válido.',
        'user-disabled' => 'Esta conta foi desativada.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email ou palavra-passe incorretos.',
        'email-already-in-use' => 'Já existe uma conta com este email.',
        'weak-password' => 'A palavra-passe deve ter pelo menos 6 caracteres.',
        'too-many-requests' => 'Demasiadas tentativas. Tente novamente daqui a pouco.',
        'network-request-failed' => 'Sem ligação à internet.',
        'operation-not-allowed' => 'Este método de entrada não está ativo no Firebase.',
        _ => 'Não foi possível concluir o pedido (${e.code}).',
      };
}
