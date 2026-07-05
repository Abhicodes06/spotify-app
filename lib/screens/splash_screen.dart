import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/theme/app_colors.dart';
import '../models/user_model.dart';
import '../providers/providers.dart';
import '../screens/auth/blocked_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/user/user_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final cred = FirebaseAuth.instance.currentUser;
    if (cred == null) {
      _replace(const LoginScreen());
      return;
    }

    final container = ProviderScope.containerOf(context);
    final authSvc = container.read(authServiceProvider);
    await authSvc.ensureUserFirestoreDoc(
      cred.uid,
      email: cred.email ?? '',
      name: cred.displayName ?? 'Listener',
      photoUrl: cred.photoURL ?? '',
    );

    final userSnap = await FirebaseFirestore.instance
        .collection(FbCollections.users)
        .doc(cred.uid)
        .get();

    if (!mounted) return;

    if (!userSnap.exists) {
      _replace(const LoginScreen());
      return;
    }

    final user = UserModel.fromDoc(userSnap);

    container.invalidate(userProfileProvider);

    final settings =
        await container.read(firestoreServiceProvider).appSettingsStream().first;

    if (settings?.maintenanceMode == true && !user.isAdmin) {
      _replace(const MaintenanceScreen());
      return;
    }

    if (user.isBlocked) {
      _replace(const BlockedScreen());
      return;
    }

    _replace(const UserShell());
  }

  void _replace(Widget page) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            colors: [
              Color(0xFF124124),
              AppColors.background,
            ],
            center: Alignment(-.3, -.6),
            radius: .95,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.music_video_rounded, size: 90, color: AppColors.accent),
              SizedBox(height: 20),
              Text(
                'SoundWave',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  fontSize: 42,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 46),
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown before app shell while maintenance toggles exclude non-admin users.
class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const msg =
        'SoundWave is undergoing scheduled maintenance. Please try again shortly.';
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.build_circle_rounded, size: 68, color: AppColors.accent),
            const SizedBox(height: 26),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 32),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surfaceElevated,
              ),
              onPressed: () async {
                await ref.read(authServiceProvider).signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                  (_) => false,
                );
              },
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
