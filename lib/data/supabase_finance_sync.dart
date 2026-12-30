import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/financial_goal.dart';
import '../models/transaction.dart';
import 'secure_finance_repository.dart';

class SupabaseFinanceSync {
  SupabaseFinanceSync(this._client);
  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  Future<FinanceSnapshot> pull() async {
    final userId = _userId;
    final rows = await Future.wait([
      _client.from('profiles').select('display_name').eq('user_id', userId).maybeSingle(),
      _client.from('transactions').select().eq('user_id', userId),
      _client.from('financial_goals').select().eq('user_id', userId),
      _client.from('category_budgets').select().eq('user_id', userId),
    ]);
    final profile = rows[0] as Map<String, dynamic>?;
    final transactionRows = rows[1] as List<dynamic>;
    final goalRows = rows[2] as List<dynamic>;
    final budgetRows = rows[3] as List<dynamic>;
    final categories = <String>{'Moradia', 'Mercado', 'Transporte', 'Saúde', 'Lazer', 'Renda', 'Outros'};
    final transactions = transactionRows.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      categories.add(row['category'] as String);
      return Transaction(
        id: row['client_id'] as String,
        title: row['title'] as String,
        category: row['category'] as String,
        amount: (row['amount'] as num).toDouble(),
        date: formatTransactionDate(DateTime.parse(row['transaction_date'] as String)),
        income: row['is_income'] as bool,
        recurring: row['is_recurring'] as bool,
        recurrenceThrough: row['recurrence_through'] == null
            ? null
            : formatTransactionDate(DateTime.parse(row['recurrence_through'] as String)),
        recurrenceSourceId: row['recurrence_source_client_id'] as String?,
      );
    }).toList();
    final goals = goalRows.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      return FinancialGoal(
        name: row['name'] as String,
        target: (row['target_amount'] as num).toDouble(),
        saved: (row['saved_amount'] as num).toDouble(),
        deadline: DateTime.parse(row['deadline'] as String),
      );
    }).toList();
    final budgets = <String, double>{};
    for (final raw in budgetRows) {
      final row = Map<String, dynamic>.from(raw as Map);
      budgets[row['category'] as String] = (row['monthly_limit'] as num).toDouble();
    }
    return FinanceSnapshot(
      transactions: transactions,
      categories: categories.toList(),
      goals: goals,
      budgets: budgets,
      displayName: profile?['display_name'] as String? ?? '',
    );
  }

  Future<void> push(FinanceSnapshot snapshot) async {
    final userId = _userId;
    await _client.from('profiles').upsert({
      'user_id': userId,
      'display_name': snapshot.displayName,
    });
    if (snapshot.transactions.isNotEmpty) {
      await _client.from('transactions').upsert(snapshot.transactions.map((item) {
        final date = transactionDate(item.date)!;
        return {
          'user_id': userId,
          'client_id': item.id,
          'title': item.title,
          'category': item.category,
          'amount': item.amount,
          'transaction_date': _isoDate(date),
          'is_income': item.income,
          'is_recurring': item.recurring,
          'recurrence_through': item.recurrenceThrough == null
              ? null
              : _isoDate(transactionDate(item.recurrenceThrough!)!),
          'recurrence_source_client_id': item.recurrenceSourceId,
        };
      }).toList(), onConflict: 'user_id,client_id');
    }
    if (snapshot.goals.isNotEmpty) {
      await _client.from('financial_goals').upsert(snapshot.goals.map((item) => {
        'user_id': userId,
        'client_id': _goalClientId(item),
        'name': item.name,
        'target_amount': item.target,
        'saved_amount': item.saved,
        'deadline': _isoDate(item.deadline),
      }).toList(), onConflict: 'user_id,client_id');
    }
    if (snapshot.budgets.isNotEmpty) {
      await _client.from('category_budgets').upsert(snapshot.budgets.entries.map((item) => {
        'user_id': userId,
        'category': item.key,
        'monthly_limit': item.value,
      }).toList(), onConflict: 'user_id,category');
    }
  }

  String _goalClientId(FinancialGoal goal) =>
      '${goal.name.trim().toLowerCase()}-${goal.deadline.toIso8601String().substring(0, 10)}';

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
