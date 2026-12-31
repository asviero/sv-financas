import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/secure_finance_repository.dart';
import 'data/supabase_finance_sync.dart';
import 'models/financial_goal.dart';
import 'models/transaction.dart';
import 'screens/assistant_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/movements_screen.dart';
import 'screens/planning_screen.dart';
import 'screens/profile_screen.dart';
import 'services/recurring_reminder_service.dart';
import 'theme/app_theme.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
        url: supabaseUrl, publishableKey: supabasePublishableKey);
  }
  runApp(const SVFinancasApp());
}

class SVFinancasApp extends StatefulWidget {
  const SVFinancasApp({super.key});

  @override
  State<SVFinancasApp> createState() => _SVFinancasAppState();
}

class _SVFinancasAppState extends State<SVFinancasApp> {
  final preferences = SecureFinanceRepository();
  bool darkMode = false;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    try {
      final enabled = await preferences.readDarkMode();
      if (mounted) setState(() => darkMode = enabled);
    } catch (_) {}
  }

  void _toggleDarkMode() {
    setState(() => darkMode = !darkMode);
    preferences.writeDarkMode(darkMode).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'sv',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
        home: supabaseUrl.isEmpty || supabasePublishableKey.isEmpty
            ? FinanceHome(darkMode: darkMode, onToggleDarkMode: _toggleDarkMode)
            : AuthGate(
                darkMode: darkMode,
                onToggleDarkMode: _toggleDarkMode,
              ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate(
      {super.key, required this.darkMode, required this.onToggleDarkMode});
  final bool darkMode;
  final VoidCallback onToggleDarkMode;

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (Supabase.instance.client.auth.currentSession != null) {
          return FinanceHome(
              darkMode: darkMode, onToggleDarkMode: onToggleDarkMode);
        }
        return const AuthScreen();
      });
}

class FinanceHome extends StatefulWidget {
  const FinanceHome(
      {super.key, required this.darkMode, required this.onToggleDarkMode});
  final bool darkMode;
  final VoidCallback onToggleDarkMode;

  @override
  State<FinanceHome> createState() => _FinanceHomeState();
}

class _FinanceHomeState extends State<FinanceHome> with WidgetsBindingObserver {
  final repository = SecureFinanceRepository();
  SupabaseFinanceSync? get cloudSync =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty
          ? SupabaseFinanceSync(Supabase.instance.client)
          : null;
  final recurrenceReminders = RecurringReminderService();
  int tab = 0;
  bool showBalance = true;
  final categories = <String>[
    'Moradia',
    'Mercado',
    'Transporte',
    'Saúde',
    'Lazer',
    'Renda',
    'Outros'
  ];
  final transactions = <Transaction>[];
  final goals = <FinancialGoal>[];
  final budgets = <String, double>{};
  String displayName = '';
  bool dataReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && dataReady) {
      _processRecurring();
    }
  }

  Future<void> _loadData() async {
    try {
      var snapshot = await repository.load();
      final cloud = cloudSync;
      if (cloud != null) {
        final remote = await cloud.pull();
        if (remote.transactions.isEmpty &&
            remote.goals.isEmpty &&
            remote.budgets.isEmpty) {
          await cloud.push(snapshot);
        } else {
          snapshot = remote;
          await repository.save(remote);
        }
      }
      if (!mounted) return;
      setState(() {
        transactions.addAll(snapshot.transactions);
        goals.addAll(snapshot.goals);
        budgets.addAll(snapshot.budgets);
        displayName = snapshot.displayName;
        for (final category in snapshot.categories) {
          if (!categories.contains(category)) {
            categories.add(category);
          }
        }
      });
      dataReady = true;
      await _processRecurring();
    } catch (_) {}
  }

  Future<void> _processRecurring() async {
    final changed = _generateDueOccurrences();
    if (changed && mounted) setState(() {});
    if (changed) await _saveData();
    await recurrenceReminders.scheduleFor(transactions);
  }

  Future<void> _saveData() async {
    try {
      await repository.save(FinanceSnapshot(
          transactions: transactions,
          categories: categories,
          goals: goals,
          budgets: budgets,
          displayName: displayName));
      await cloudSync?.push(FinanceSnapshot(
          transactions: transactions,
          categories: categories,
          goals: goals,
          budgets: budgets,
          displayName: displayName));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Não foi possível salvar os dados protegidos neste dispositivo.')));
      }
    }
  }

  bool _generateDueOccurrences() {
    final today = DateTime.now();
    var changed = false;
    final additions = <Transaction>[];
    for (var index = 0; index < transactions.length; index++) {
      final template = transactions[index];
      if (!template.recurring) continue;
      final previous =
          transactionDate(template.recurrenceThrough ?? template.date);
      if (previous == null) continue;
      var next = nextMonthlyOccurrence(template.date,
          from: previous.add(const Duration(days: 1)));
      var safety = 0;
      while (next != null && !next.isAfter(today) && safety < 120) {
        final date = formatTransactionDate(next);
        final alreadyAdded = transactions.any((item) =>
                item.recurrenceSourceId == template.id && item.date == date) ||
            additions.any((item) =>
                item.recurrenceSourceId == template.id && item.date == date);
        if (!alreadyAdded) {
          additions.add(Transaction(
            id: '${template.id}-${next.year}${next.month.toString().padLeft(2, '0')}',
            title: template.title,
            category: template.category,
            amount: template.amount,
            date: date,
            income: template.income,
            recurrenceSourceId: template.id,
          ));
          changed = true;
        }
        final due = DateTime(next.year, next.month, next.day);
        transactions[index] = Transaction(
          id: template.id,
          title: template.title,
          category: template.category,
          amount: template.amount,
          date: template.date,
          income: template.income,
          recurring: template.recurring,
          recurrenceThrough: formatTransactionDate(due),
        );
        next = nextMonthlyOccurrence(template.date,
            from: due.add(const Duration(days: 1)));
        safety++;
        changed = true;
      }
    }
    if (additions.isNotEmpty) transactions.addAll(additions);
    return changed;
  }

  Future<void> deleteAllData() async {
    try {
      await repository.clear();
      await cloudSync?.clear();
      if (!mounted) return;
      setState(() {
        transactions.clear();
        goals.clear();
        budgets.clear();
        displayName = '';
        categories
          ..clear()
          ..addAll([
            'Moradia',
            'Mercado',
            'Transporte',
            'Saúde',
            'Lazer',
            'Renda',
            'Outros'
          ]);
      });
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dados locais removidos.')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Não foi possível remover os dados protegidos.')));
      }
    }
  }

  bool _hasOccurred(Transaction transaction) {
    final date = transactionDate(transaction.date);
    final today = DateTime.now();
    return date != null &&
        !DateTime(date.year, date.month, date.day)
            .isAfter(DateTime(today.year, today.month, today.day));
  }

  double get income => transactions
      .where((t) => t.income && _hasOccurred(t))
      .fold(0, (total, t) => total + t.amount);
  double get expenses => transactions
      .where((t) => !t.income && _hasOccurred(t))
      .fold(0, (total, t) => total + t.amount);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        transactions: transactions,
        income: income,
        expenses: expenses,
        displayName: displayName,
        showBalance: showBalance,
        onToggleBalance: () => setState(() => showBalance = !showBalance),
        onViewMovements: () => setState(() => tab = 1),
      ),
      MovementsScreen(
        transactions: transactions,
        income: income,
        expenses: expenses,
        onEdit: editTransaction,
        onDelete: deleteTransaction,
      ),
      AssistantScreen(
          transactions: transactions, income: income, expenses: expenses),
      PlanningScreen(
        income: income,
        expenses: expenses,
        transactions: transactions,
        goals: goals,
        categories:
            categories.where((category) => category != 'Renda').toList(),
        budgets: budgets,
        onGoalsChanged: () {
          setState(() {});
          _saveData();
        },
        onBudgetsChanged: () {
          setState(() {});
          _saveData();
        },
      ),
      ProfileScreen(
        transactions: transactions,
        onDeleteAllData: deleteAllData,
        darkMode: widget.darkMode,
        onToggleDarkMode: widget.onToggleDarkMode,
        displayName: displayName,
        onNameChanged: (value) {
          setState(() => displayName = value);
          _saveData();
        },
        authenticated: supabaseUrl.isNotEmpty &&
            Supabase.instance.client.auth.currentSession != null,
        onSignOut: () => Supabase.instance.client.auth.signOut(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 64,
        leading: const Padding(
          padding: EdgeInsets.only(left: 18),
          child: CircleAvatar(
            backgroundColor: AppColors.navy,
            child: Text('SV',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
        title: Text('sv',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface)),
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Você está em dia. Nenhum aviso novo.')),
            ),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
          top: false, child: IndexedStack(index: tab, children: pages)),
      floatingActionButton: tab == 1
          ? FloatingActionButton.extended(
              onPressed: addTransaction,
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: widget.darkMode
            ? const Color(0xFF1E5E50)
            : AppColors.emerald.withValues(alpha: .12),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.grid_view_rounded), label: 'Início'),
          NavigationDestination(
              icon: Icon(Icons.swap_horiz_rounded), label: 'Movimentos'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'SV IA'),
          NavigationDestination(
              icon: Icon(Icons.track_changes_rounded), label: 'Planos'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded), label: 'Perfil'),
        ],
      ),
    );
  }

  void addTransaction() => showTransactionForm();

  void editTransaction(Transaction transaction) =>
      showTransactionForm(existing: transaction);

  Future<void> deleteTransaction(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir movimentação?'),
        content: Text('O registro “${transaction.title}” será removido.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Excluir')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => transactions.remove(transaction));
      _saveData();
      recurrenceReminders.scheduleFor(transactions);
    }
  }

  void showTransactionForm({Transaction? existing}) {
    final title = TextEditingController(text: existing?.title ?? '');
    final amount = TextEditingController(
        text: existing?.amount.toStringAsFixed(2).replaceAll('.', ',') ?? '');
    bool isIncome = existing?.income ?? false;
    bool recurring = existing?.recurring ?? false;
    String category = existing?.category ?? 'Outros';
    DateTime date = _parseTransactionDate(existing?.date) ?? DateTime.now();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
              existing == null ? 'Nova movimentação' : 'Editar movimentação'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Descrição')),
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: categories
                      .map((item) =>
                          DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => category = value ?? category),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      final newCategory = await _askForCategory(dialogContext);
                      if (newCategory != null && mounted) {
                        setState(() => categories.add(newCategory));
                        _saveData();
                        setDialogState(() => category = newCategory);
                      }
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Adicionar categoria'),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: date,
                        firstDate: DateTime(2000),
                        lastDate:
                            DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) setDialogState(() => date = picked);
                    },
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                        'Data: ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      isIncome ? 'Receber todo mês' : 'Repetir todo mês',
                      style: const TextStyle(fontSize: 13)),
                  value: recurring,
                  onChanged: (value) =>
                      setDialogState(() => recurring = value ?? false),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                        value: false,
                        label: Text('Despesa'),
                        icon: Icon(Icons.north_east)),
                    ButtonSegment(
                        value: true,
                        label: Text('Receita'),
                        icon: Icon(Icons.south_west)),
                  ],
                  selected: {isIncome},
                  onSelectionChanged: (value) =>
                      setDialogState(() => isIncome = value.first),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(amount.text.replaceAll(',', '.'));
                if (title.text.trim().isEmpty || value == null || value <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Informe uma descrição e um valor válido.')),
                  );
                  return;
                }
                final updated = Transaction(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.text.trim(),
                  category: category,
                  amount: value,
                  date:
                      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
                  income: isIncome,
                  recurring: recurring,
                  recurrenceThrough: recurring
                      ? (existing == null ||
                              existing.date != formatTransactionDate(date)
                          ? formatTransactionDate(date)
                          : existing.recurrenceThrough ??
                              formatTransactionDate(date))
                      : null,
                  recurrenceSourceId: existing?.recurrenceSourceId,
                );
                setState(() {
                  if (existing == null) {
                    transactions.insert(0, updated);
                  } else {
                    final index = transactions.indexOf(existing);
                    if (index >= 0) transactions[index] = updated;
                  }
                });
                _saveData();
                if (updated.recurring) {
                  recurrenceReminders.requestPermission().then((granted) {
                    if (granted) recurrenceReminders.scheduleFor(transactions);
                    if (!granted && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'Lembretes desativados: permita notificações nas configurações do aparelho.')));
                    }
                  });
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _parseTransactionDate(String? value) {
    if (value == null) return null;
    final parts = value.split('/');
    if (parts.length != 3) return DateTime.tryParse(value);
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  Future<String?> _askForCategory(BuildContext dialogContext) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text('Nova categoria'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(labelText: 'Nome da categoria'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              final duplicate = categories
                  .any((item) => item.toLowerCase() == value.toLowerCase());
              if (duplicate) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Essa categoria já existe.')));
                return;
              }
              Navigator.pop(context, value);
            },
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
    return result;
  }
}
