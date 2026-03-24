import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/app_role.dart';
import '../services/dairy_service.dart';
import 'screens/daily_entry_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/setup_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.service,
    required this.role,
    required this.onSignOut,
    required this.onSetEnglish,
    required this.onSetUrdu,
    required this.onCreateServantAccount,
  });

  final DairyService service;
  final AppRole role;
  final Future<void> Function() onSignOut;
  final VoidCallback onSetEnglish;
  final VoidCallback onSetUrdu;
  final Future<void> Function({
    required String name,
    required String email,
    required String password,
  })
  onCreateServantAccount;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.service.initialize();
  }

  Future<void> _handleSignOut() async {
    await widget.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final screens = role == AppRole.owner
        ? <Widget>[
            SetupScreen(
              service: widget.service,
              onCreateServantAccount: widget.onCreateServantAccount,
            ),
            ReportsScreen(service: widget.service),
          ]
        : <Widget>[DailyEntryScreen(service: widget.service)];

    final destinations = role == AppRole.owner
        ? <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.settings_suggest_outlined),
              selectedIcon: const Icon(Icons.settings_suggest),
              label: context.t('setup'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.assessment_outlined),
              selectedIcon: const Icon(Icons.assessment),
              label: context.t('reports'),
            ),
          ]
        : <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.edit_note_outlined),
              selectedIcon: const Icon(Icons.edit_note),
              label: context.t('dailyEntry'),
            ),
          ];

    final safeSelectedIndex = _selectedIndex < screens.length
        ? _selectedIndex
        : 0;

    return AnimatedBuilder(
      animation: widget.service,
      builder: (context, _) {
        if (widget.service.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final topSummary = [
          '${widget.service.totalCattleCount} ${context.t('count').toLowerCase()}',
          '${widget.service.feedItems.length} ${context.t('feedType').toLowerCase()}',
          '${widget.service.clients.length} ${context.t('clients').toLowerCase()}',
        ].join(' • ');

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${context.t('appTitle')} (${role == AppRole.owner ? context.t('owner') : context.t('servant')})',
            ),
            actions: [
              PopupMenuButton<String>(
                tooltip: context.t('language'),
                onSelected: (value) {
                  if (value == 'en') {
                    widget.onSetEnglish();
                  } else {
                    widget.onSetUrdu();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'en', child: Text(context.t('english'))),
                  PopupMenuItem(value: 'ur', child: Text(context.t('urdu'))),
                ],
                icon: const Icon(Icons.language),
              ),
              IconButton(
                onPressed: _handleSignOut,
                tooltip: context.t('signOut'),
                icon: const Icon(Icons.logout),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    role == AppRole.owner
                        ? topSummary
                        : context.t('servantOnlySummary'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          body: IndexedStack(index: safeSelectedIndex, children: screens),
          bottomNavigationBar: destinations.length >= 2
              ? NavigationBar(
                  selectedIndex: safeSelectedIndex,
                  onDestinationSelected: (value) {
                    setState(() {
                      _selectedIndex = value;
                    });
                  },
                  destinations: destinations,
                )
              : null,
        );
      },
    );
  }
}
