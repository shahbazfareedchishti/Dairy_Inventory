import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../services/dairy_service.dart';
import '../utils/formatters.dart';
import '../widgets/section_card.dart';

class DailyEntryScreen extends StatefulWidget {
  const DailyEntryScreen({super.key, required this.service});

  final DairyService service;

  @override
  State<DailyEntryScreen> createState() => _DailyEntryScreenState();
}

class _DailyEntryScreenState extends State<DailyEntryScreen> {
  final _feedQuantityController = TextEditingController(text: '0');
  final _feedServantController = TextEditingController();
  final _feedNotesController = TextEditingController();

  final _milkQuantityController = TextEditingController(text: '0');
  final _milkServantController = TextEditingController();
  final _milkNotesController = TextEditingController();

  DateTime _feedDate = DateTime.now();
  DateTime _milkDate = DateTime.now();

  String? _selectedFeedId;
  String? _selectedClientId;

  @override
  void dispose() {
    _feedQuantityController.dispose();
    _feedServantController.dispose();
    _feedNotesController.dispose();
    _milkQuantityController.dispose();
    _milkServantController.dispose();
    _milkNotesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      onSelected(picked);
    }
  }

  Future<void> _saveFeedLog() async {
    final feedId = _selectedFeedId;
    if (feedId == null) {
      _showMessage(context.t('selectFeedFirst'), isError: true);
      return;
    }

    try {
      await widget.service.addFeedLog(
        feedItemId: feedId,
        quantityKg: double.tryParse(_feedQuantityController.text.trim()) ?? 0,
        date: _feedDate,
        servantName: _feedServantController.text,
        notes: _feedNotesController.text,
      );

      _feedQuantityController.text = '0';
      _feedNotesController.clear();
      if (!mounted) {
        return;
      }
      _showMessage(context.t('feedEntrySaved'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _saveMilkLog() async {
    final clientId = _selectedClientId;
    if (clientId == null) {
      _showMessage(context.t('selectClientFirst'), isError: true);
      return;
    }

    try {
      await widget.service.addMilkDelivery(
        clientId: clientId,
        quantityLiters:
            double.tryParse(_milkQuantityController.text.trim()) ?? 0,
        date: _milkDate,
        servantName: _milkServantController.text,
        notes: _milkNotesController.text,
      );

      _milkQuantityController.text = '0';
      _milkNotesController.clear();
      if (!mounted) {
        return;
      }
      _showMessage(context.t('milkEntrySaved'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        SectionCard(
          title: context.t('feedGiven'),
          subtitle: context.t('feedGivenSubtitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedFeedId,
                      decoration: InputDecoration(
                        labelText: context.t('feedType'),
                      ),
                      items: service.feedItems
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: service.feedItems.isEmpty
                          ? null
                          : (value) {
                              setState(() {
                                _selectedFeedId = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () {
                      _pickDate(
                        initialDate: _feedDate,
                        onSelected: (value) {
                          setState(() {
                            _feedDate = value;
                          });
                        },
                      );
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('${context.t('date')}: ${formatDate(_feedDate)}'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _feedServantController,
                      decoration: InputDecoration(
                        labelText: context.t('servantName'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _feedQuantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.t('quantityKg'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _feedNotesController,
                decoration: InputDecoration(
                  labelText: context.t('notesOptional'),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: service.feedItems.isEmpty ? null : _saveFeedLog,
                  icon: const Icon(Icons.save_alt),
                  label: Text(context.t('saveFeedEntry')),
                ),
              ),
              if (service.feedItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.t('ownerSetupFeedFirst'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: context.t('milkDelivered'),
          subtitle: context.t('milkDeliveredSubtitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedClientId,
                      decoration: InputDecoration(
                        labelText: context.t('client'),
                      ),
                      items: service.clients
                          .map(
                            (client) => DropdownMenuItem<String>(
                              value: client.id,
                              child: Text(client.name),
                            ),
                          )
                          .toList(),
                      onChanged: service.clients.isEmpty
                          ? null
                          : (value) {
                              setState(() {
                                _selectedClientId = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () {
                      _pickDate(
                        initialDate: _milkDate,
                        onSelected: (value) {
                          setState(() {
                            _milkDate = value;
                          });
                        },
                      );
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('${context.t('date')}: ${formatDate(_milkDate)}'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _milkServantController,
                      decoration: InputDecoration(
                        labelText: context.t('servantName'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _milkQuantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.t('liters'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _milkNotesController,
                decoration: InputDecoration(
                  labelText: context.t('notesOptional'),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: service.clients.isEmpty ? null : _saveMilkLog,
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: Text(context.t('saveMilkDelivery')),
                ),
              ),
              if (service.clients.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.t('ownerSetupClientFirst'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
