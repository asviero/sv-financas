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

  Map<String, Object?> toJson() => {
        'name': name,
        'target': target,
        'saved': saved,
        'deadline': deadline.toIso8601String(),
      };

  factory FinancialGoal.fromJson(Map<String, dynamic> json) => FinancialGoal(
        name: json['name'] as String,
        target: (json['target'] as num).toDouble(),
        saved: (json['saved'] as num).toDouble(),
        deadline: DateTime.parse(json['deadline'] as String),
      );
}
