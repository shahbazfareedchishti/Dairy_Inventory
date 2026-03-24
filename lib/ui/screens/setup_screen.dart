import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/domain_models.dart';
import '../../services/dairy_service.dart';
import '../utils/formatters.dart';
import '../widgets/section_card.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.service,
    this.onCreateServantAccount,
  });

  final DairyService service;
  final Future<void> Function({
    required String name,
    required String email,
    required String password,
  })?
  onCreateServantAccount;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _cattleNameController = TextEditingController();
  final _cattleBreedController = TextEditingController();
  final _cattleCountController = TextEditingController(text: '1');
  final _cattleNotesController = TextEditingController();

  final _feedNameController = TextEditingController();
  final _feedStockController = TextEditingController(text: '0');
  final _restockQtyController = TextEditingController(text: '0');

  final _clientNameController = TextEditingController();
  final _clientPhoneController = TextEditingController();

  final _servantNameController = TextEditingController();
  final _servantEmailController = TextEditingController();
  final _servantPasswordController = TextEditingController();

  ClientCycleType _selectedCycleType = ClientCycleType.monthly;
  String? _selectedRestockFeedId;
  bool _creatingServant = false;

  String _cycleLabel(ClientCycleType cycle) {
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
  void dispose() {
    _cattleNameController.dispose();
    _cattleBreedController.dispose();
    _cattleCountController.dispose();
    _cattleNotesController.dispose();
    _feedNameController.dispose();
    _feedStockController.dispose();
    _restockQtyController.dispose();
    _clientNameController.dispose();
    _clientPhoneController.dispose();
    _servantNameController.dispose();
    _servantEmailController.dispose();
    _servantPasswordController.dispose();
    super.dispose();
  }

  Future<void> _addCattleGroup() async {
    try {
      await widget.service.addCattleGroup(
        name: _cattleNameController.text,
        breed: _cattleBreedController.text,
        count: int.tryParse(_cattleCountController.text.trim()) ?? 0,
        notes: _cattleNotesController.text,
      );

      _cattleNameController.clear();
      _cattleBreedController.clear();
      _cattleCountController.text = '1';
      _cattleNotesController.clear();

      if (!mounted) {
        return;
      }
      _showMessage(context.t('cattleGroupAdded'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _addFeedItem() async {
    try {
      await widget.service.addFeedItem(
        name: _feedNameController.text,
        openingStockKg: double.tryParse(_feedStockController.text.trim()) ?? -1,
      );

      _feedNameController.clear();
      _feedStockController.text = '0';
      if (!mounted) {
        return;
      }
      _showMessage(context.t('feedItemAdded'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _restockFeed() async {
    final feedId = _selectedRestockFeedId;
    if (feedId == null) {
      _showMessage(context.t('selectFeedItemFirst'), isError: true);
      return;
    }

    try {
      await widget.service.restockFeed(
        feedItemId: feedId,
        quantityKg: double.tryParse(_restockQtyController.text.trim()) ?? 0,
      );

      _restockQtyController.text = '0';
      if (!mounted) {
        return;
      }
      _showMessage(context.t('feedRestocked'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _addClient() async {
    try {
      await widget.service.addClient(
        name: _clientNameController.text,
        cycleType: _selectedCycleType,
        phone: _clientPhoneController.text,
      );

      _clientNameController.clear();
      _clientPhoneController.clear();

      if (!mounted) {
        return;
      }
      _showMessage(context.t('clientAdded'));
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _createServantAccount() async {
    final callback = widget.onCreateServantAccount;
    if (callback == null) {
      return;
    }

    setState(() {
      _creatingServant = true;
    });

    try {
      await callback(
        name: _servantNameController.text,
        email: _servantEmailController.text,
        password: _servantPasswordController.text,
      );

      _servantNameController.clear();
      _servantEmailController.clear();
      _servantPasswordController.clear();
      if (!mounted) {
        return;
      }
      _showMessage(context.t('servantAccountCreated'));
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage(context.t('servantAccountCreateFailed'), isError: true);
    }

    if (mounted) {
      setState(() {
        _creatingServant = false;
      });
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
          title: context.t('cattleSetup'),
          subtitle: context.t('cattleSetupSubtitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _cattleNameController,
                decoration: InputDecoration(
                  labelText: context.t('groupName'),
                  hintText: context.t('groupNameHint'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cattleBreedController,
                      decoration: InputDecoration(
                        labelText: context.t('breed'),
                        hintText: context.t('breedHint'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _cattleCountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.t('count'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _cattleNotesController,
                decoration: InputDecoration(
                  labelText: context.t('notesOptional'),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _addCattleGroup,
                  icon: const Icon(Icons.add),
                  label: Text(context.t('addCattleGroup')),
                ),
              ),
              const SizedBox(height: 12),
              if (service.cattleGroups.isEmpty)
                Text(context.t('noCattleGroups'))
              else
                Column(
                  children: service.cattleGroups
                      .map(
                        (item) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${item.name} (${item.count})'),
                          subtitle: Text(
                            '${item.breed} • ${context.t('added')} ${formatDate(item.createdAt)}',
                          ),
                          trailing: item.notes == null
                              ? null
                              : Icon(
                                  Icons.sticky_note_2_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: context.t('feedInventory'),
          subtitle: context.t('feedInventorySubtitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _feedNameController,
                      decoration: InputDecoration(
                        labelText: context.t('feedName'),
                        hintText: context.t('feedNameHint'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _feedStockController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.t('openingKg'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _addFeedItem,
                  icon: const Icon(Icons.add),
                  label: Text(context.t('addFeedItem')),
                ),
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedRestockFeedId,
                      decoration: InputDecoration(
                        labelText: context.t('restockFeedItem'),
                      ),
                      items: service.feedItems
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedRestockFeedId = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _restockQtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.t('addKg'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: service.feedItems.isEmpty ? null : _restockFeed,
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(context.t('restock')),
                ),
              ),
              const SizedBox(height: 12),
              if (service.feedItems.isEmpty)
                Text(context.t('noFeedItems'))
              else
                Column(
                  children: service.feedItems
                      .map(
                        (item) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.name),
                          subtitle: Text(
                            '${context.t('stock')}: ${formatKg(item.stockKg)}',
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: context.t('clients'),
          subtitle: context.t('clientsSubtitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _clientNameController,
                decoration: InputDecoration(labelText: context.t('clientName')),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _clientPhoneController,
                      decoration: InputDecoration(
                        labelText: context.t('phoneOptional'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<ClientCycleType>(
                      initialValue: _selectedCycleType,
                      decoration: InputDecoration(
                        labelText: context.t('cycle'),
                      ),
                      items: ClientCycleType.values
                          .map(
                            (cycle) => DropdownMenuItem<ClientCycleType>(
                              value: cycle,
                              child: Text(_cycleLabel(cycle)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setState(() {
                          _selectedCycleType = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _addClient,
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(context.t('addClient')),
                ),
              ),
              const SizedBox(height: 12),
              if (service.clients.isEmpty)
                Text(context.t('noClients'))
              else
                Column(
                  children: service.clients
                      .map(
                        (client) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(client.name),
                          subtitle: Text(
                            [
                              if (client.phone != null) client.phone!,
                              '${context.t('cyclePrefix')}: ${_cycleLabel(client.cycleType)}',
                            ].join(' • '),
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
        if (widget.onCreateServantAccount != null) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: context.t('createServantAccounts'),
            subtitle: context.t('createServantAccountsSubtitle'),
            child: Column(
              children: [
                TextField(
                  controller: _servantNameController,
                  decoration: InputDecoration(
                    labelText: context.t('servantFullName'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _servantEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.t('servantEmail'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _servantPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: context.t('servantPassword'),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _creatingServant ? null : _createServantAccount,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(context.t('createServantAccount')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
