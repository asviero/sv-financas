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
}

String formatMoney(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
