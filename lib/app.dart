import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'features/shell/app_shell.dart';

class MediCareApp extends StatelessWidget {
  const MediCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: const Locale('pt', 'PT'),
      supportedLocales: const [Locale('pt', 'PT'), Locale('pt')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => _PhoneFrame(child: child!),
      home: const AppShell(),
    );
  }
}

/// Em ecrãs largos (demo na web), mostra a app numa "moldura" de telemóvel.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  final Widget child;

  static const _phoneWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < 700) return child;

    final height = math.min(media.size.height - 48, 900.0);
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Container(
          width: _phoneWidth,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: scheme.outline, width: 6),
            boxShadow: const [BoxShadow(blurRadius: 40, color: Colors.black26)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: MediaQuery(
              data: media.copyWith(size: Size(_phoneWidth - 12, height - 12), padding: EdgeInsets.zero),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
