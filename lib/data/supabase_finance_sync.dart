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
    final profile = await _client
        .from('profiles')
        .select('display_name')
        .eq('user_id', userId)
        .maybeSingle();
    final transactionRows =
        await _client.from('transactions').select().eq('user_id', userId);
    final goalRows =
        await _client.from('financial_goals').select().eq('user_id', userId);
    final budgetRows =
        await _client.from('category_budgets').select().eq('user_id', userId);
    final categories = <String>{
      'Moradia',
      'Mercado',
      'Transporte',
      'Saúde',
      'Lazer',
      'Renda',
      'Outros'
    };
    final transactions = transactionRows.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      categories.add(row['category'] as String);
      return Transaction(
        id: row['client_id'] as String,
        title: row['title'] as String,
        category: row['category'] as String,
        amount: (row['amount'] as num).toDouble(),
        date: formatTransactionDate(
            DateTime.parse(row['transaction_date'] as String)),
        income: row['is_income'] as bool,
        recurring: row['is_recurring'] as bool,
        recurrenceThrough: row['recurrence_through'] == null
            ? null
            : formatTransactionDate(
                DateTime.parse(row['recurrence_through'] as String)),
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
      budgets[row['category'] as String] =
          (row['monthly_limit'] as num).toDouble();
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
    final oldTransactions = await _client
        .from('transactions')
        .select('id,client_id')
        .eq('user_id', userId);
    final keepTransactionIds = snapshot.transactions.map((e) => e.id).toSet();
    for (final row in oldTransactions) {
      if (!keepTransactionIds.contains(row['client_id'])) {
        await _client
            .from('transactions')
            .delete()
            .eq('id', row['id'])
            .eq('user_id', userId);
      }
    }
    final oldGoals = await _client
        .from('financial_goals')
        .select('id,client_id')
        .eq('user_id', userId);
    final keepGoalIds = snapshot.goals.map((e) => e.id).toSet();
    for (final row in oldGoals) {
      if (!keepGoalIds.contains(row['client_id'])) {
        await _client
            .from('financial_goals')
            .delete()
            .eq('id', row['id'])
            .eq('user_id', userId);
      }
    }
    final oldBudgets = await _client
        .from('category_budgets')
        .select('id,category')
        .eq('user_id', userId);
    for (final row in oldBudgets) {
      if (!snapshot.budgets.containsKey(row['category'])) {
        await _client
            .from('category_budgets')
            .delete()
            .eq('id', row['id'])
            .eq('user_id', userId);
      }
    }
    if (snapshot.transactions.isNotEmpty) {
      await _client.from('transactions').upsert(
          snapshot.transactions.map((item) {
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
          }).toList(),
          onConflict: 'user_id,client_id');
    }
    if (snapshot.goals.isNotEmpty) {
      await _client.from('financial_goals').upsert(
          snapshot.goals
              .map((item) => {
                    'user_id': userId,
                    'client_id': item.id,
                    'name': item.name,
                    'target_amount': item.target,
                    'saved_amount': item.saved,
                    'deadline': _isoDate(item.deadline),
                  })
              .toList(),
          onConflict: 'user_id,client_id');
    }
    if (snapshot.budgets.isNotEmpty) {
      await _client.from('category_budgets').upsert(
          snapshot.budgets.entries
              .map((item) => {
                    'user_id': userId,
                    'category': item.key,
                    'monthly_limit': item.value,
                  })
              .toList(),
          onConflict: 'user_id,category');
    }
  }

  Future<void> clear() async {
    final userId = _userId;
    await _client.from('transactions').delete().eq('user_id', userId);
    await _client.from('financial_goals').delete().eq('user_id', userId);
    await _client.from('category_budgets').delete().eq('user_id', userId);
    await _client
        .from('profiles')
        .update({'display_name': ''}).eq('user_id', userId);
  }

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
