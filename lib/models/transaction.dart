class Transaction {
  const Transaction({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    required this.income,
    this.recurring = false,
    this.recurrenceThrough,
    this.recurrenceSourceId,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final String date;
  final bool income;
  final bool recurring;
  final String? recurrenceThrough;
  final String? recurrenceSourceId;

  Map<String, Object?> toJson() => {
        'title': title,
        'category': category,
        'amount': amount,
        'date': date,
        'income': income,
        'recurring': recurring,
        'id': id,
        'recurrenceThrough': recurrenceThrough,
        'recurrenceSourceId': recurrenceSourceId,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: json['title'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        date: json['date'] as String,
        income: json['income'] as bool,
        recurring: json['recurring'] as bool? ?? false,
        recurrenceThrough: json['recurrenceThrough'] as String?,
        recurrenceSourceId: json['recurrenceSourceId'] as String?,
      );
}

String formatMoney(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

DateTime? transactionDate(String value) {
  final parts = value.split('/');
  if (parts.length != 3) return DateTime.tryParse(value);
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;
  return DateTime(year, month, day);
}

DateTime? nextMonthlyOccurrence(String value, {DateTime? from}) {
  final original = transactionDate(value);
  if (original == null) return null;
  final current = from ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  var year = original.year;
  var month = original.month;
  if (original.isBefore(today)) {
    year = today.year;
    month = today.month;
  }
  DateTime candidateFor(int y, int m) {
    final maxDay = DateTime(y, m + 1, 0).day;
    return DateTime(y, m, original.day.clamp(1, maxDay));
  }

  var candidate = candidateFor(year, month);
  if (candidate.isBefore(today)) {
    month += 1;
    if (month > 12) {
      month = 1;
      year += 1;
    }
    candidate = candidateFor(year, month);
  }
  return candidate;
}

String formatTransactionDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
