import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'auth/auth_service.dart';
import 'data/in_memory_dairy_repository.dart';
import 'l10n/app_strings.dart';
import 'l10n/language_controller.dart';
import 'models/app_role.dart';
import 'services/dairy_service.dart';
import 'ui/home_page.dart';
import 'ui/screens/login_screen.dart';

void main() {
  runApp(const DairyInventoryApp());
}

class DairyInventoryApp extends StatefulWidget {
  const DairyInventoryApp({
    super.key,
    this.initializeFirebase = _defaultInitializeFirebase,
  });

  final Future<void> Function() initializeFirebase;

  static Future<void> _defaultInitializeFirebase() async {
    await Firebase.initializeApp();
  }

  @override
  State<DairyInventoryApp> createState() => _DairyInventoryAppState();
}

class _DairyInventoryAppState extends State<DairyInventoryApp> {
  late final DairyService _service;
  late final AuthService _authService;
  late final LanguageController _languageController;
  late Future<void> _firebaseInitFuture;

  @override
  void initState() {
    super.initState();
    _service = DairyService(
      repository: InMemoryDairyRepository(seedDemoData: true),
    );
    _authService = AuthService();
    _languageController = LanguageController();
    _firebaseInitFuture = widget.initializeFirebase();
  }

  @override
  void dispose() {
    _service.dispose();
    _languageController.dispose();
    super.dispose();
  }

  void _retryFirebaseInit() {
    setState(() {
      _firebaseInitFuture = widget.initializeFirebase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _languageController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Dairy Farm Inventory',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0E7490),
            ),
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),
          locale: _languageController.locale,
          supportedLocales: const [Locale('en'), Locale('ur')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: !kIsWeb && defaultTargetPlatform == TargetPlatform.linux
              ? _UnsupportedPlatformScreen(
                  languageController: _languageController,
                )
              : FutureBuilder<void>(
                  future: _firebaseInitFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (snapshot.hasError) {
                      return _FirebaseInitError(
                        onRetry: _retryFirebaseInit,
                        languageController: _languageController,
                      );
                    }

                    return _AuthGate(
                      authService: _authService,
                      dairyService: _service,
                      languageController: _languageController,
                    );
                  },
                ),
        );
      },
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({
    required this.authService,
    required this.dairyService,
    required this.languageController,
  });

  final AuthService authService;
  final DairyService dairyService;
  final LanguageController languageController;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnapshot.data;
        if (user == null) {
          return LoginScreen(
            authService: authService,
            onSetEnglish: languageController.setEnglish,
            onSetUrdu: languageController.setUrdu,
          );
        }

        return FutureBuilder<AppRole?>(
          future: authService.resolveRole(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState != ConnectionState.done) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final role = roleSnapshot.data;
            if (role == null) {
              return _RoleMissingScreen(
                user: user,
                onSignOut: authService.signOut,
                languageController: languageController,
              );
            }

            return HomePage(
              service: dairyService,
              role: role,
              onSignOut: authService.signOut,
              onSetEnglish: languageController.setEnglish,
              onSetUrdu: languageController.setUrdu,
              onCreateServantAccount: authService.createServantAccount,
            );
          },
        );
      },
    );
  }
}

class _RoleMissingScreen extends StatelessWidget {
  const _RoleMissingScreen({
    required this.user,
    required this.onSignOut,
    required this.languageController,
  });

  final User user;
  final Future<void> Function() onSignOut;
  final LanguageController languageController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('accessDenied')),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.t('language'),
            onSelected: (value) {
              if (value == 'en') {
                languageController.setEnglish();
              } else {
                languageController.setUrdu();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'en', child: Text(context.t('english'))),
              PopupMenuItem(value: 'ur', child: Text(context.t('urdu'))),
            ],
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.block_outlined, size: 42),
                    const SizedBox(height: 12),
                    Text(context.t('roleMissing'), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      context.t('roleDocPathHint'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    SelectableText(
                      'users/${user.uid}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.t('roleDocFieldsHint'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onSignOut,
                      icon: const Icon(Icons.logout),
                      label: Text(context.t('signOut')),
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

class _FirebaseInitError extends StatelessWidget {
  const _FirebaseInitError({
    required this.onRetry,
    required this.languageController,
  });

  final VoidCallback onRetry;
  final LanguageController languageController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('appTitle')),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.t('language'),
            onSelected: (value) {
              if (value == 'en') {
                languageController.setEnglish();
              } else {
                languageController.setUrdu();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'en', child: Text(context.t('english'))),
              PopupMenuItem(value: 'ur', child: Text(context.t('urdu'))),
            ],
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_outlined, size: 46),
                    const SizedBox(height: 12),
                    Text(
                      context.t('firebaseInitFailed'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.t('retry')),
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

class _UnsupportedPlatformScreen extends StatelessWidget {
  const _UnsupportedPlatformScreen({required this.languageController});

  final LanguageController languageController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('appTitle')),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.t('language'),
            onSelected: (value) {
              if (value == 'en') {
                languageController.setEnglish();
              } else {
                languageController.setUrdu();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'en', child: Text(context.t('english'))),
              PopupMenuItem(value: 'ur', child: Text(context.t('urdu'))),
            ],
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.phonelink_erase_outlined, size: 46),
                    const SizedBox(height: 12),
                    Text(
                      context.t('firebasePlatformUnsupported'),
                      textAlign: TextAlign.center,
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
