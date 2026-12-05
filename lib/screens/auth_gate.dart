import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../widgets/app_widgets.dart';
import 'auth_screen.dart';
import 'change_password_screen.dart';
import 'create_business_screen.dart';
import 'owner_dashboard.dart';
import 'worker_workspace.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.state});

  final AppState state;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _listenerUid;
  String? _staleAnonymousUid;

  void _clearLegacyAnonymousSession(User user) {
    if (_staleAnonymousUid == user.uid) return;
    _staleAnonymousUid = user.uid;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      widget.state.stopNetworkListeners();
      try {
        await widget.state.firebase.signOut();
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.state.firebaseReady) {
      return _SetupProblem(
        title: 'Firebase could not initialize',
        message: widget.state.firebaseError ??
            'Copy google-services.json into android/app/ and rebuild the app.',
      );
    }

    return StreamBuilder<User?>(
      stream: widget.state.firebase.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _SetupProblem(
            title: 'Authentication error',
            message: authSnapshot.error.toString(),
            onReset: () async {
              widget.state.stopNetworkListeners();
              await widget.state.firebase.signOut();
            },
          );
        }

        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen(message: 'Checking your account...');
        }

        final user = authSnapshot.data;

        if (user == null) {
          _listenerUid = null;
          _staleAnonymousUid = null;
          return AuthScreen(state: widget.state);
        }

        // Previous RongaBiz builds used Anonymous Authentication. Because this
        // build intentionally keeps the same Android application ID, Firebase
        // may restore that old anonymous session after an app update. An
        // anonymous account has no owner/worker profile, so the old code stayed
        // on a spinner forever. Clear it once and show the new Email/Password
        // login flow.
        if (user.isAnonymous) {
          _clearLegacyAnonymousSession(user);
          return const _LoadingScreen(
            message: 'Updating RongaBiz account access...',
          );
        }

        if (_listenerUid != user.uid) {
          _listenerUid = user.uid;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.state.startNetworkListeners();
          });
        }

        return StreamBuilder<UserProfile?>(
          stream: widget.state.firebase.profileStream(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return _SetupProblem(
                title: 'Could not load your RongaBiz profile',
                message: profileSnapshot.error.toString(),
                onReset: () async {
                  widget.state.stopNetworkListeners();
                  await widget.state.firebase.signOut();
                },
              );
            }

            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen(
                message: 'Loading your business access...',
              );
            }

            final profile = profileSnapshot.data;

            // A null profile is different from "still loading". This can occur
            // with a stale Firebase Auth account, or briefly during first owner
            // registration before the user document is written. We show a
            // recoverable screen instead of an endless spinner. If the owner
            // registration write completes, this StreamBuilder updates
            // automatically.
            if (profile == null) {
              return _MissingProfileScreen(
                email: user.email ?? '',
                onSignOut: () async {
                  widget.state.stopNetworkListeners();
                  await widget.state.firebase.signOut();
                },
              );
            }

            if (!profile.active) {
              return WorkerWorkspace(
                state: widget.state,
                profile: profile,
              );
            }

            if (profile.mustChangePassword && !profile.isOwner) {
              return ChangePasswordScreen(state: widget.state);
            }

            if (profile.isOwner) {
              if (profile.businessId == null ||
                  profile.businessId!.isEmpty) {
                return CreateBusinessScreen(state: widget.state);
              }

              return OwnerDashboard(
                state: widget.state,
                profile: profile,
              );
            }

            return WorkerWorkspace(
              state: widget.state,
              profile: profile,
            );
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(size: 64),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF69768A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissingProfileScreen extends StatelessWidget {
  const _MissingProfileScreen({
    required this.email,
    required this.onSignOut,
  });

  final String email;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: AppCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.manage_accounts_outlined,
                      size: 56,
                      color: Color(0xFF1E63FF),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Account setup is incomplete',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email.isEmpty
                          ? 'Firebase signed this device into an account, but there is no RongaBiz owner or worker profile for it.'
                          : 'Firebase signed in $email, but there is no RongaBiz owner or worker profile for this account.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF69768A),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'If you just registered as an owner, wait a moment. If this is an old account from an earlier build, sign out and use the new owner/worker login.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8994A5),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onSignOut,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Reset session & sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupProblem extends StatelessWidget {
  const _SetupProblem({
    required this.title,
    required this.message,
    this.onReset,
  });

  final String title;
  final String message;
  final Future<void> Function()? onReset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    SelectableText(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF69768A),
                        height: 1.45,
                      ),
                    ),
                    if (onReset != null) ...[
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: onReset,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reset login'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
