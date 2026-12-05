import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/auth_gate.dart';
import 'services/firebase_service.dart';
import 'services/revenuecat_service.dart';
import 'widgets/app_widgets.dart';
import 'widgets/update_gate.dart';

/// Lets app-wide snackbars (e.g. the update "Restart" prompt) show on any
/// screen.
final GlobalKey<ScaffoldMessengerState> rootMessengerKey =
GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final state = AppState(
    revenueCat: RevenueCatService(),
    firebase: FirebaseService(),
  );
  await state.initialize();

  runApp(RongaBizApp(state: state));
}

class RongaBizApp extends StatelessWidget {
  const RongaBizApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final scheme = ColorScheme.fromSeed(
          seedColor: BizColors.blue,
          brightness: Brightness.light,
        ).copyWith(
          primary: BizColors.blue,
          secondary: BizColors.emerald,
          surface: BizColors.surface,
          onSurface: BizColors.navy,
          outlineVariant: BizColors.line,
          surfaceContainerHighest: const Color(0xFFEEF2F8),
        );

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'RongaBiz',
          scaffoldMessengerKey: rootMessengerKey,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: scheme,
            scaffoldBackgroundColor: BizColors.background,
            fontFamily: 'Roboto',
            textTheme: const TextTheme(
              headlineLarge: TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.2,
              ),
              headlineMedium: TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w900,
                letterSpacing: -.95,
              ),
              headlineSmall: TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w900,
                letterSpacing: -.8,
              ),
              titleLarge: TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w900,
                letterSpacing: -.4,
              ),
              titleMedium: TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w800,
              ),
              bodyLarge: TextStyle(
                color: Color(0xFF26354A),
                height: 1.45,
              ),
              bodyMedium: TextStyle(
                color: BizColors.muted,
                height: 1.45,
              ),
            ),
            appBarTheme: const AppBarTheme(
              elevation: 0,
              centerTitle: false,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              foregroundColor: BizColors.navy,
              titleTextStyle: TextStyle(
                color: BizColors.navy,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: -.4,
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: BizColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: BizColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: BizColors.blue, width: 1.7),
              ),
              hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
              prefixIconColor: BizColors.muted,
              suffixIconColor: BizColors.muted,
              labelStyle: const TextStyle(
                color: BizColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 54),
                backgroundColor: BizColors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 54),
                foregroundColor: BizColors.navy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                side: const BorderSide(color: Color(0xFFD8E0EC)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            floatingActionButtonTheme: FloatingActionButtonThemeData(
              backgroundColor: BizColors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            chipTheme: ChipThemeData(
              selectedColor: BizColors.blue.withOpacity(.12),
              backgroundColor: Colors.white,
              side: const BorderSide(color: BizColors.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              labelStyle: const TextStyle(
                color: BizColors.navy,
                fontWeight: FontWeight.w700,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            dividerTheme: const DividerThemeData(
              color: BizColors.line,
              thickness: 1,
              space: 1,
            ),
            cardTheme: CardThemeData(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            popupMenuTheme: PopupMenuThemeData(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              backgroundColor: BizColors.navy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          home: UpdateGate(
            messengerKey: rootMessengerKey,
            child: AuthGate(state: state),
          ),
        );
      },
    );
  }
}