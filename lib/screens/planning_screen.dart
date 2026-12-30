import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../models/financial_goal.dart';
import '../models/transaction.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen(
      {super.key,
      required this.income,
      required this.expenses,
      required this.transactions,
      required this.goals,
      required this.categories,
      required this.budgets,
      required this.onGoalsChanged,
      required this.onBudgetsChanged});
  final double income;
  final double expenses;
  final List<Transaction> transactions;
  final List<FinancialGoal> goals;
  final List<String> categories;
  final Map<String, double> budgets;
  final VoidCallback onGoalsChanged;
  final VoidCallback onBudgetsChanged;

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  final price = TextEditingController();
  final monthlyRate = TextEditingController(text: '0');
  int installments = 1;
  String simulationType = 'Compra parcelada';
  double? get simulatedPrice => _parseAmount(price.text);
  double? get simulatedRate => _parseAmount(monthlyRate.text);

  double? get estimatedInstallment {
    final amount = simulatedPrice;
    final rate = simulatedRate;
    if (amount == null || amount <= 0 || rate == null || rate < 0) return null;
    if (simulationType == 'Compra parcelada' || rate == 0) {
      return amount / installments;
    }
    final monthlyRateDecimal = rate / 100;
    final factor = math.pow(1 + monthlyRateDecimal, installments);
    return amount * monthlyRateDecimal * factor / (factor - 1);
  }

  @override
  void dispose() {
    price.dispose();
    monthlyRate.dispose();
    super.dispose();
  }

  List<Transaction> get _thisMonth {
    final today = DateTime.now();
    return widget.transactions.where((transaction) {
      final parts = transaction.date.split('/');
      if (parts.length != 3) return false;
      final date = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
      return date != null &&
          date.year == today.year &&
          date.month == today.month;
    }).toList();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('Planejamento',
              style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          const Text('Pequenos passos, planos maiores.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 20),
          if (widget.goals.isEmpty)
            const Card(
                child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Metas financeiras',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink)),
                          SizedBox(height: 8),
                          Text(
                              'Crie uma meta para acompanhar aportes, prazos e progresso.',
                              style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                  height: 1.5))
                        ])))
          else
            ...widget.goals.map(_goalCard),
          const SizedBox(height: 20),
          FilledButton.icon(
              onPressed: createGoal,
              icon: const Icon(Icons.add),
              label: const Text('Criar nova meta')),
          const SizedBox(height: 26),
          const Text('Simulador financeiro',
              style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Compare o impacto mensal de uma compra ou empréstimo.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 12),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                            initialValue: simulationType,
                            decoration: InputDecoration(
                                labelText: 'Tipo de simulação'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'Compra parcelada',
                                  child: Text('Compra parcelada')),
                              DropdownMenuItem(
                                  value: 'Empréstimo',
                                  child: Text('Empréstimo')),
                            ],
                            onChanged: (value) => setState(() {
                                  simulationType = value ?? 'Compra parcelada';
                                })),
                        const SizedBox(height: 12),
                        TextField(
                            controller: price,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                                labelText: simulationType == 'Empréstimo'
                                    ? 'Valor solicitado (R\$)'
                                    : 'Valor da compra (R\$)',
                                prefixIcon: Icon(Icons.shopping_bag_outlined))),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                            initialValue: installments,
                            decoration: InputDecoration(
                                labelText: simulationType == 'Empréstimo'
                                    ? 'Prazo (meses)'
                                    : 'Parcelas'),
                            items: List.generate(24, (i) => i + 1)
                                .map((n) => DropdownMenuItem(
                                    value: n,
                                    child: Text(
                                        '$n ${n == 1 ? 'parcela' : 'parcelas'}')))
                                .toList(),
                            onChanged: (value) =>
                                setState(() => installments = value ?? 1)),
                        if (simulationType == 'Empréstimo') ...[
                          const SizedBox(height: 12),
                          TextField(
                              controller: monthlyRate,
                              onChanged: (_) => setState(() {}),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Juros ao mês (%)',
                                  prefixIcon: Icon(Icons.percent))),
                        ],
                        if (estimatedInstallment != null) ...[
                          const SizedBox(height: 16),
                          _ScenarioResult(
                              principal: simulatedPrice!,
                              monthly: estimatedInstallment!,
                              installments: installments,
                              interest: simulationType == 'Empréstimo',
                              available: widget.income - widget.expenses),
                        ],
                      ]))),
          const SizedBox(height: 26),
          const Text('Resumo do mês',
              style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _MonthlySummary(transactions: _thisMonth),
          const SizedBox(height: 24),
          const Text('Orçamento por categoria',
              style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (widget.budgets.isEmpty)
            const Text(
                'Defina limites para acompanhar seus gastos por categoria.',
                style: TextStyle(color: AppColors.muted, fontSize: 12))
          else
            ...widget.budgets.entries.map(_budgetCard),
          const SizedBox(height: 8),
          OutlinedButton.icon(
              onPressed: _editBudget,
              icon: const Icon(Icons.add),
              label: const Text('Definir orçamento')),
        ],
      );

  Widget _budgetCard(MapEntry<String, double> item) {
    final spent = _thisMonth
        .where((t) => !t.income && t.category == item.key)
        .fold(0.0, (sum, t) => sum + t.amount);
    final progress =
        item.value <= 0 ? 0.0 : (spent / item.value).clamp(0.0, 1.0);
    final over = spent > item.value;
    return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(item.key,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600))),
                IconButton(
                    tooltip: 'Remover orçamento',
                    onPressed: () {
                      setState(() => widget.budgets.remove(item.key));
                      widget.onBudgetsChanged();
                    },
                    icon: const Icon(Icons.delete_outline, size: 19))
              ]),
              ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE8EEF1),
                      color: over ? Colors.red : AppColors.emerald)),
              const SizedBox(height: 7),
              Text(
                  '${formatMoney(spent)} de ${formatMoney(item.value)} usados${over ? ' · limite excedido' : ''}',
                  style: TextStyle(
                      color: over ? Colors.red : AppColors.muted,
                      fontSize: 12)),
            ])));
  }

  Future<void> _editBudget() async {
    if (widget.categories.isEmpty) return;
    final amount = TextEditingController();
    String category = widget.categories.first;
    final result = await showDialog<(String, double)>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (dialogContext, setDialog) => AlertDialog(
                  title: const Text('Definir orçamento'),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration:
                            const InputDecoration(labelText: 'Categoria'),
                        items: widget.categories
                            .map((item) => DropdownMenuItem(
                                value: item, child: Text(item)))
                            .toList(),
                        onChanged: (value) =>
                            setDialog(() => category = value ?? category)),
                    TextField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Limite mensal (R\$)')),
                  ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () {
                          final value = _parseAmount(amount.text);
                          if (value == null || value <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Informe um limite maior que zero.')));
                            return;
                          }
                          Navigator.pop(dialogContext, (category, value));
                        },
                        child: const Text('Salvar'))
                  ],
                )));
    if (result != null && mounted) {
      setState(() => widget.budgets[result.$1] = result.$2);
      widget.onBudgetsChanged();
    }
  }

  Widget _goalCard(FinancialGoal goal) {
    final progress = (goal.saved / goal.target).clamp(0.0, 1.0);
    final remaining = (goal.target - goal.saved).clamp(0.0, goal.target);
    final months = goal.deadline.difference(DateTime.now()).inDays / 30.44;
    final monthly = months <= 0 ? remaining : remaining / months;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(goal.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        fontSize: 16))),
            IconButton(
                tooltip: 'Adicionar valor guardado',
                onPressed: () => addContribution(goal),
                icon: const Icon(Icons.add_circle_outline,
                    color: AppColors.emerald))
          ]),
          Text(
              'Meta: ${formatMoney(goal.target)} · Prazo: ${_date(goal.deadline)}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  backgroundColor: const Color(0xFFE8EEF1),
                  color: AppColors.emerald)),
          const SizedBox(height: 8),
          Text(
              '${formatMoney(goal.saved)} guardados · ${(progress * 100).round()}%',
              style: const TextStyle(
                  color: AppColors.emerald,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          Text('Aporte estimado: ${formatMoney(monthly)} por mês',
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ),
    );
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> createGoal() async {
    final name = TextEditingController();
    final target = TextEditingController();
    final saved = TextEditingController(text: '0');
    DateTime deadline = DateTime.now().add(const Duration(days: 180));
    final result = await showDialog<FinancialGoal>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
                title: const Text('Criar meta'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: name,
                      decoration:
                          const InputDecoration(labelText: 'Nome da meta')),
                  TextField(
                      controller: target,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Valor desejado (R\$)')),
                  TextField(
                      controller: saved,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Já guardado (R\$)')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: deadline,
                            firstDate: DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 3650)));
                        if (picked != null) {
                          setDialogState(() => deadline = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text('Prazo: ${_date(deadline)}')),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () {
                        final targetValue = _parseAmount(target.text);
                        final savedValue = _parseAmount(saved.text);
                        if (name.text.trim().isEmpty ||
                            targetValue == null ||
                            targetValue <= 0 ||
                            savedValue == null ||
                            savedValue < 0 ||
                            savedValue > targetValue) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Revise o nome e os valores da meta.')));
                          return;
                        }
                        Navigator.pop(
                            dialogContext,
                            FinancialGoal(
                                name: name.text.trim(),
                                target: targetValue,
                                saved: savedValue,
                                deadline: deadline));
                      },
                      child: const Text('Salvar'))
                ],
              )),
    );
    if (result != null && mounted) {
      setState(() => widget.goals.add(result));
      widget.onGoalsChanged();
    }
  }

  Future<void> addContribution(FinancialGoal goal) async {
    final amount = TextEditingController();
    final contribution = await showDialog<double>(
        context: context,
        builder: (dialogContext) => AlertDialog(
                title: Text('Adicionar a ${goal.name}'),
                content: TextField(
                    controller: amount,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Valor guardado (R\$)')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () {
                        final value = _parseAmount(amount.text);
                        if (value == null || value <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Informe um valor maior que zero.')));
                          return;
                        }
                        Navigator.pop(dialogContext, value);
                      },
                      child: const Text('Adicionar'))
                ]));
    if (contribution != null && mounted) {
      setState(() =>
          goal.saved = (goal.saved + contribution).clamp(0.0, goal.target));
      widget.onGoalsChanged();
    }
  }

  double? _parseAmount(String input) {
    final normalized = input.trim().replaceAll(' ', '');
    if (normalized.contains(',') && normalized.contains('.')) {
      return double.tryParse(
          normalized.replaceAll('.', '').replaceAll(',', '.'));
    }
    return double.tryParse(normalized.replaceAll(',', '.'));
  }
}

class _MonthlySummary extends StatelessWidget {
  const _MonthlySummary({required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final income = transactions
        .where((t) => t.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final expenses = transactions
        .where((t) => !t.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final categories = <String, double>{};
    for (final transaction in transactions.where((t) => !t.income)) {
      categories.update(
          transaction.category, (value) => value + transaction.amount,
          ifAbsent: () => transaction.amount);
    }
    final sortedCategories = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: transactions.isEmpty
                ? const Text('Não há movimentações registradas neste mês.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Row(children: [
                          Expanded(
                              child: _ReportValue(
                                  label: 'Entradas',
                                  value: income,
                                  color: AppColors.emerald)),
                          Expanded(
                              child: _ReportValue(
                                  label: 'Saídas',
                                  value: expenses,
                                  color: const Color(0xFFD48743)))
                        ]),
                        const SizedBox(height: 10),
                        _ReportValue(
                            label: 'Diferença registrada',
                            value: income - expenses,
                            color: income >= expenses
                                ? AppColors.emerald
                                : Colors.red),
                        if (sortedCategories.isNotEmpty) ...[
                          const Divider(height: 24),
                          const Text('Despesas por categoria',
                              style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                          const SizedBox(height: 8),
                          ...sortedCategories.map((item) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(children: [
                                Expanded(
                                    child: Text(item.key,
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12))),
                                Text(formatMoney(item.value),
                                    style: const TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600))
                              ]))),
                        ],
                        const SizedBox(height: 8),
                        const Text(
                            'Resumo calculado apenas com os registros deste mês neste dispositivo.',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 11)),
                      ])));
  }
}

class _ReportValue extends StatelessWidget {
  const _ReportValue(
      {required this.label, required this.value, required this.color});
  final String label;
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        const SizedBox(height: 4),
        Text(formatMoney(value),
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w700))
      ]);
}

class _ScenarioResult extends StatelessWidget {
  const _ScenarioResult(
      {required this.principal,
      required this.monthly,
      required this.installments,
      required this.interest,
      required this.available});
  final double principal, monthly;
  final int installments;
  final bool interest;
  final double available;
  @override
  Widget build(BuildContext context) {
    final after = available - monthly;
    final total = monthly * installments;
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFECF7F3),
            borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Parcela estimada: ${formatMoney(monthly)} / mês',
              style: const TextStyle(
                  color: AppColors.ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Total estimado: ${formatMoney(total)}',
              style: const TextStyle(color: AppColors.ink, fontSize: 12)),
          if (interest) ...[
            const SizedBox(height: 4),
            Text('Juros estimados: ${formatMoney(total - principal)}',
                style: const TextStyle(color: AppColors.ink, fontSize: 12)),
          ],
          const SizedBox(height: 6),
          Text('Disponível registrado após a parcela: ${formatMoney(after)}',
              style: TextStyle(
                  color: after < 0 ? Colors.red.shade700 : AppColors.emerald,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 7),
          Text(
              interest
                  ? 'Estimativa com parcelas fixas e taxa mensal informada. Não inclui tarifas, impostos ou condições específicas do credor.'
                  : 'Cálculo sem juros e sem despesas futuras não cadastradas.',
              style:
                  TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4)),
        ]));
  }
}
