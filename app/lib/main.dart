import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MealBalanceApp());
}

class MealBalanceApp extends StatelessWidget {
  const MealBalanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MealBalanceModel.withSampleData(),
      child: MaterialApp(
        title: 'Essensgeld',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<MealBalanceModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Essensgeld – Demo'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BalanceHeader(totalBalance: model.totalBalanceCents),
          const SizedBox(height: 16),
          const Text('Spieler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...model.players.map((p) => _PlayerTile(player: p)),
          const SizedBox(height: 24),
          const Text('Letzte Buchungen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (model.transactions.isEmpty)
            const Text('Noch keine Buchungen.')
          else
            ...model.transactions.take(10).map((t) => _TransactionTile(transaction: t)),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'meal',
            onPressed: () => _showAddMealDialog(context),
            label: const Text('Essentag'),
            icon: const Icon(Icons.restaurant),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'topup',
            onPressed: () => _showTopUpDialog(context),
            label: const Text('Aufladen'),
            icon: const Icon(Icons.add_card),
          ),
        ],
      ),
    );
  }

  Future<void> _showTopUpDialog(BuildContext context) async {
    final model = context.read<MealBalanceModel>();
    Player? selected = model.players.first;
    final amountController = TextEditingController(text: '10.00');

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Guthaben aufladen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<Player>(
                value: selected,
                isExpanded: true,
                onChanged: (p) => selected = p,
                items: [
                  for (final p in model.players)
                    DropdownMenuItem(value: p, child: Text(p.name)),
                ],
              ),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Betrag in EUR'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
            FilledButton(
              onPressed: () {
                final amount = _parseEuroToCents(amountController.text);
                if (selected != null && amount > 0) {
                  model.topUp(selected!, amount);
                }
                Navigator.pop(context);
              },
              child: const Text('Speichern'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddMealDialog(BuildContext context) async {
    final model = context.read<MealBalanceModel>();
    final amountController = TextEditingController(text: '5.00');
    final selected = <String, bool>{for (final p in model.players) p.id: true};

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Essentag buchen'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Betrag pro Person (EUR)'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Teilnehmer'),
                    ...model.players.map(
                      (p) => CheckboxListTile(
                        value: selected[p.id] ?? false,
                        onChanged: (value) => setState(() {
                          selected[p.id] = value ?? false;
                        }),
                        title: Text(p.name),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
                FilledButton(
                  onPressed: () {
                    final amountCents = _parseEuroToCents(amountController.text);
                    final participantIds = selected.entries
                        .where((e) => e.value)
                        .map((e) => e.key)
                        .toList();

                    if (amountCents > 0 && participantIds.isNotEmpty) {
                      model.bookMeal('Gemeinsames Essen', amountCents, participantIds);
                    }
                    Navigator.pop(context);
                  },
                  child: const Text('Speichern'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

int _parseEuroToCents(String input) {
  final normalized = input.replaceAll(',', '.');
  final value = double.tryParse(normalized) ?? 0;
  return (value * 100).round();
}

class _BalanceHeader extends StatelessWidget {
  const _BalanceHeader({required this.totalBalance});

  final int totalBalance;

  @override
  Widget build(BuildContext context) {
    final color = totalBalance >= 0 ? Colors.teal : Colors.red;

    return Card(
      elevation: 0,
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gesamtguthaben', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(_formatCents(totalBalance), style: TextStyle(fontSize: 22, color: color)),
              ],
            ),
            Icon(Icons.account_balance_wallet, color: color),
          ],
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final model = context.read<MealBalanceModel>();
    final balanceColor = player.balanceCents >= 0 ? Colors.teal : Colors.red;

    return Card(
      child: ListTile(
        title: Text(player.name),
        subtitle: Text('Saldo: ${_formatCents(player.balanceCents)}', style: TextStyle(color: balanceColor)),
        trailing: IconButton(
          icon: const Icon(Icons.add_card),
          onPressed: () => _quickTopUp(context, model, player),
        ),
      ),
    );
  }

  void _quickTopUp(BuildContext context, MealBalanceModel model, Player player) {
    model.topUp(player, 500);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('5,00 € für ${player.name} aufgeladen.')),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});

  final MealTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final color = transaction.amountCents >= 0 ? Colors.teal : Colors.red;
    return ListTile(
      dense: true,
      leading: Icon(transaction.amountCents >= 0 ? Icons.add : Icons.remove, color: color),
      title: Text(transaction.title),
      subtitle: Text(transaction.timestamp.toLocal().toString()),
      trailing: Text(_formatCents(transaction.amountCents), style: TextStyle(color: color)),
    );
  }
}

String _formatCents(int cents) {
  final isNegative = cents < 0;
  final absCents = cents.abs();
  final euros = absCents ~/ 100;
  final remainder = absCents % 100;
  final formatted = '${isNegative ? '-' : ''}${euros.toString()}.${remainder.toString().padLeft(2, '0')} €';
  return formatted.replaceAll('.', ',');
}

class Player {
  Player({required this.id, required this.name, required this.balanceCents});

  final String id;
  final String name;
  int balanceCents;
}

class MealTransaction {
  MealTransaction({required this.title, required this.amountCents, required this.timestamp});

  final String title;
  final int amountCents;
  final DateTime timestamp;
}

class MealBalanceModel extends ChangeNotifier {
  MealBalanceModel({required this.players});

  MealBalanceModel.withSampleData()
      : players = [
          Player(id: '1', name: 'Alex', balanceCents: 1500),
          Player(id: '2', name: 'Sam', balanceCents: 800),
          Player(id: '3', name: 'Jamie', balanceCents: -200),
        ];

  final List<Player> players;
  final List<MealTransaction> transactions = [];

  int get totalBalanceCents => players.fold(0, (sum, p) => sum + p.balanceCents);

  void topUp(Player player, int amountCents) {
    player.balanceCents += amountCents;
    transactions.insert(
      0,
      MealTransaction(
        title: 'Aufladung ${player.name}',
        amountCents: amountCents,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void bookMeal(String title, int amountPerPersonCents, List<String> participantIds) {
    for (final player in players.where((p) => participantIds.contains(p.id))) {
      player.balanceCents -= amountPerPersonCents;
      transactions.insert(
        0,
        MealTransaction(
          title: '$title – ${player.name}',
          amountCents: -amountPerPersonCents,
          timestamp: DateTime.now(),
        ),
      );
    }
    notifyListeners();
  }
}
