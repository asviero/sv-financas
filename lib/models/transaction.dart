class Transaction {
  const Transaction({
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    required this.income,
    this.recurring = false,
  });

  final String title;
  final String category;
  final double amount;
  final String date;
  final bool income;
  final bool recurring;

  Map<String, Object?> toJson() => {
        'title': title,
        'category': category,
        'amount': amount,
        'date': date,
        'income': income,
        'recurring': recurring,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        title: json['title'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        date: json['date'] as String,
        income: json['income'] as bool,
        recurring: json['recurring'] as bool? ?? false,
      );
}

String formatMoney(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
