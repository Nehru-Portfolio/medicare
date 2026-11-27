import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth_service.dart';
import '../../state/providers.dart';
import '../shell/app_shell.dart';
import 'login_screen.dart';

/// Nome indicado no registo, usado para criar o perfil da conta nova.
class PendingName extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? name) => state = name;
}

final pendingNameProvider = NotifierProvider<PendingName, String?>(PendingName.new);

/// Decide o que mostrar: entrada (sem sessão), preparação da conta ou a app.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return auth.when(
      loading: () => const _Splash(),
      error: (error, _) => _Splash(message: 'Erro de autenticação: $error'),
      data: (user) => user == null ? const LoginScreen() : _ProfileGate(key: ValueKey(user.uid), user: user),
    );
  }
}

/// Garante que a conta tem perfil antes de abrir a app.
/// - Conta demo nova: preenche com os dados de demonstração.
/// - Conta registada nova: cria o perfil com o nome indicado.
class _ProfileGate extends ConsumerStatefulWidget {
  const _ProfileGate({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends ConsumerState<_ProfileGate> {
  bool _preparing = false;
  Object? _error;

  Future<void> _prepare() async {
    if (_preparing) return;
    setState(() {
      _preparing = true;
      _error = null;
    });
    final data = ref.read(userDataServiceProvider);
    final user = widget.user;
    try {
      if (user.isAnonymous) {
        await data.seedDemo(user.uid, ref.read(clockProvider)());
      } else {
        final pending = ref.read(pendingNameProvider);
        final fallback = (user.email ?? '').split('@').first;
        await data.createProfile(user.uid, (pending == null || pending.trim().isEmpty) ? fallback : pending);
        ref.read(pendingNameProvider.notifier).set(null);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileStreamProvider);
    return profile.when(
      loading: () => const _Splash(),
      error: (error, _) => _Splash(message: 'Não foi possível carregar o perfil.\n$error'),
      data: (value) {
        if (value != null) return const AppShell();
        if (_error != null) {
          return _Splash(
            message: 'Não foi possível preparar a conta.\n$_error',
            action: FilledButton(onPressed: _prepare, child: const Text('Tentar novamente')),
          );
        }
        if (!_preparing) WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
        return _Splash(
          message: widget.user.isAnonymous ? 'A preparar a conta de demonstração…' : 'A criar o seu perfil…',
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({this.message, this.action});

  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.health_and_safety_rounded, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 24),
              if (action == null) const CircularProgressIndicator(),
              if (message != null) ...[
                const SizedBox(height: 16),
                Text(message!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              ],
              if (action != null) ...[const SizedBox(height: 16), action!],
            ],
          ),
        ),
      ),
    );
  }
}
