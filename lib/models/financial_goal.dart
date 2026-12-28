class FinancialGoal {
  FinancialGoal(
      {required this.name,
      required this.target,
      required this.saved,
      required this.deadline});

  final String name;
  final double target;
  double saved;
  final DateTime deadline;
}
