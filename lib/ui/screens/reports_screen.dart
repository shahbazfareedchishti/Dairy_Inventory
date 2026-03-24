import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/domain_models.dart';
import '../../services/dairy_service.dart';
import '../utils/formatters.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.service});

  final DairyService service;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPreset _preset = ReportPreset.today;

  String _presetLabel(BuildContext context, ReportPreset preset) {
    switch (preset) {
      case ReportPreset.today:
        return context.t('today');
      case ReportPreset.last7Days:
        return context.t('last7Days');
      case ReportPreset.thisMonth:
        return context.t('thisMonth');
      case ReportPreset.all:
        return context.t('allTime');
    }
  }

  String _cycleLabel(BuildContext context, ClientCycleType cycle) {
    switch (cycle) {
      case ClientCycleType.daily:
        return context.t('daily');
      case ClientCycleType.weekly:
        return context.t('weekly');
      case ClientCycleType.monthly:
        return context.t('monthly');
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final range = ReportRange.fromPreset(_preset);
    final totalFeed = service.totalFeedKg(range);
    final totalMilk = service.totalMilkLiters(range);
    final litersPerKg = service.litersPerKg(range);

    final milkByClientEntries = service.milkByClient(range).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final feedByTypeEntries = service.feedByType(range).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final cycleSummaries = service.cycleSummaries(range);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ReportPreset.values
              .map(
                (preset) => ChoiceChip(
                  selected: _preset == preset,
                  label: Text(_presetLabel(context, preset)),
                  onSelected: (_) {
                    setState(() {
                      _preset = preset;
                    });
                  },
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        StatCard(
          title: context.t('totalFeedGiven'),
          value: formatKg(totalFeed),
          icon: Icons.set_meal_outlined,
          color: Colors.orange.shade700,
        ),
        StatCard(
          title: context.t('totalMilkDelivered'),
          value: formatLiters(totalMilk),
          icon: Icons.local_drink_outlined,
          color: Colors.blue.shade700,
        ),
        StatCard(
          title: context.t('efficiency'),
          value:
              '${litersPerKg.toStringAsFixed(2)} ${context.t('litersPerKg')}',
          icon: Icons.trending_up,
          color: Colors.green.shade700,
        ),
        const SizedBox(height: 6),
        SectionCard(
          title: context.t('milkByClient'),
          child: milkByClientEntries.isEmpty
              ? Text(context.t('noMilkInRange'))
              : Column(
                  children: milkByClientEntries
                      .map(
                        (entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.key.name),
                          subtitle: Text(
                            '${context.t('cyclePrefix')}: ${_cycleLabel(context, entry.key.cycleType)}',
                          ),
                          trailing: Text(
                            formatLiters(entry.value),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: context.t('feedByType'),
          child: feedByTypeEntries.isEmpty
              ? Text(context.t('noFeedInRange'))
              : Column(
                  children: feedByTypeEntries
                      .map(
                        (entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.key.name),
                          trailing: Text(
                            formatKg(entry.value),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: context.t('clientCycles'),
          subtitle: context.t('clientCyclesSubtitle'),
          child: cycleSummaries.isEmpty
              ? Text(context.t('noCycleInRange'))
              : Column(
                  children: cycleSummaries
                      .map(
                        (entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.clientName),
                          subtitle: Text(
                            '${_cycleLabel(context, entry.cycleType)} • ${entry.cycleId}',
                          ),
                          trailing: Text(
                            formatLiters(entry.totalLiters),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }
}
