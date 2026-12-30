import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/financial_goal.dart';
import '../models/transaction.dart';

class FinanceSnapshot {
  const FinanceSnapshot(
      {required this.transactions,
      required this.categories,
      required this.goals,
      required this.budgets,
      required this.displayName});
  final List<Transaction> transactions;
  final List<String> categories;
  final List<FinancialGoal> goals;
  final Map<String, double> budgets;
  final String displayName;
}

class SecureFinanceRepository {
  SecureFinanceRepository({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();
  static const _key = 'sv_financas.personal_data.v1';
  static const _themeKey = 'sv_financas.dark_mode.v1';
  final FlutterSecureStorage _storage;

  Future<FinanceSnapshot> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) {
      return const FinanceSnapshot(
          transactions: [],
          categories: [],
          goals: [],
          budgets: {},
          displayName: '');
    }
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return FinanceSnapshot(
      transactions: (data['transactions'] as List<dynamic>? ?? [])
          .map((item) =>
              Transaction.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      categories: (data['categories'] as List<dynamic>? ?? []).cast<String>(),
      goals: (data['goals'] as List<dynamic>? ?? [])
          .map((item) =>
              FinancialGoal.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      budgets: (data['budgets'] as Map<String, dynamic>? ?? {})
          .map((key, value) => MapEntry(key, (value as num).toDouble())),
      displayName: data['displayName'] as String? ?? '',
    );
  }

  Future<void> save(FinanceSnapshot snapshot) async {
    final data = {
      'transactions':
          snapshot.transactions.map((item) => item.toJson()).toList(),
      'categories': snapshot.categories,
      'goals': snapshot.goals.map((item) => item.toJson()).toList(),
      'budgets': snapshot.budgets,
      'displayName': snapshot.displayName,
    };
    await _storage.write(key: _key, value: jsonEncode(data));
  }

  Future<void> clear() => _storage.delete(key: _key);

  Future<bool> readDarkMode() async =>
      await _storage.read(key: _themeKey) == 'true';

  Future<void> writeDarkMode(bool enabled) =>
      _storage.write(key: _themeKey, value: enabled ? 'true' : 'false');
}
