class FinancialGoal {
  FinancialGoal(
      {String? id,
      required this.name,
      required this.target,
      required this.saved,
      required this.deadline})
      : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final String id;
  final String name;
  final double target;
  double saved;
  final DateTime deadline;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'target': target,
        'saved': saved,
        'deadline': deadline.toIso8601String(),
      };

  factory FinancialGoal.fromJson(Map<String, dynamic> json) => FinancialGoal(
        id: json['id'] as String?,
        name: json['name'] as String,
        target: (json['target'] as num).toDouble(),
        saved: (json['saved'] as num).toDouble(),
        deadline: DateTime.parse(json['deadline'] as String),
      );
}
