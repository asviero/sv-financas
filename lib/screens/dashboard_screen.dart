import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../widgets/finance_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen(
      {super.key,
      required this.transactions,
      required this.income,
      required this.expenses,
      required this.displayName,
      required this.showBalance,
      required this.onToggleBalance,
      required this.onViewMovements});
  final List<Transaction> transactions;
  final double income, expenses;
  final String displayName;
  final bool showBalance;
  final VoidCallback onToggleBalance, onViewMovements;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(DateTime.now().toLocal().toString().substring(0, 10),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1)),
          const SizedBox(height: 5),
          Text(
              displayName.trim().isEmpty
                  ? 'Seu dinheiro, com clareza.'
                  : 'Olá, ${displayName.trim()}!',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 23,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.navy, Color(0xFF1D4960)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                    child: Text('Saldo acompanhado',
                        style: TextStyle(color: Colors.white70, fontSize: 13))),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleBalance,
                    icon: Icon(
                        showBalance
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white70))
              ]),
              Text(showBalance ? formatMoney(income - expenses) : 'R\$ ••••••',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.6)),
              const SizedBox(height: 19),
              Row(children: [
                _Metric(
                    label: '↑ Receitas',
                    value: income,
                    visible: showBalance,
                    color: const Color(0xFF72E2B8)),
                const SizedBox(width: 30),
                _Metric(
                    label: '↓ Despesas',
                    value: expenses,
                    visible: showBalance,
                    color: const Color(0xFFFFC58A)),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: _QuickCard(
                    label: 'Disponível no mês',
                    value: formatMoney(income - expenses),
                    icon: Icons.account_balance_wallet_outlined,
                    color: AppColors.emerald)),
            const SizedBox(width: 12),
            Expanded(
                child: _QuickCard(
                    label: 'Movimentações',
                    value: '${transactions.length} registros',
                    icon: Icons.swap_horiz_rounded,
                    color: const Color(0xFF6179D6))),
          ]),
          const SizedBox(height: 22),
          const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Fluxo do mês',
                    style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 17)),
                Text('Este mês',
                    style: TextStyle(color: AppColors.muted, fontSize: 12))
              ]),
          const SizedBox(height: 12),
          _MonthlyFlowChart(transactions: transactions),
          const SizedBox(height: 22),
          _UpcomingRecurring(transactions: transactions),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Movimentações recentes',
                style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 17)),
            TextButton(
                onPressed: onViewMovements, child: const Text('Ver todas'))
          ]),
          if (transactions.isEmpty)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                    'Ainda não há registros. Adicione sua primeira movimentação na aba Movimentos.',
                    style: TextStyle(
                        color: AppColors.muted, fontSize: 13, height: 1.5)))
          else
            ...transactions.take(3).map((t) => TransactionTile(transaction: t)),
          const SizedBox(height: 10),
          FinanceInsightCard(
              transactions: transactions, balance: income - expenses),
        ],
      );
}

class _UpcomingRecurring extends StatelessWidget {
  const _UpcomingRecurring({required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final recurring = transactions
        .where((t) => t.recurring && !t.income)
        .toList()
      ..sort((a, b) => (nextMonthlyOccurrence(a.date) ?? DateTime(9999))
          .compareTo(nextMonthlyOccurrence(b.date) ?? DateTime(9999)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Próximas recorrências',
          style: TextStyle(
              color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 17)),
      const SizedBox(height: 10),
      if (recurring.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Despesas marcadas como mensais aparecerão aqui.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12))))
      else
        ...recurring.take(4).map((transaction) {
          final next = nextMonthlyOccurrence(transaction.date);
          final dateLabel = next == null
              ? 'Data indisponível'
              : '${next.day.toString().padLeft(2, '0')}/${next.month.toString().padLeft(2, '0')}/${next.year}';
          return Card(
              margin: const EdgeInsets.only(bottom: 7),
              child: ListTile(
                leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF2E7),
                    child: Icon(Icons.event_repeat,
                        color: Color(0xFFD48743), size: 19)),
                title: Text(transaction.title,
                    style: const TextStyle(
                        color: AppColors.ink, fontWeight: FontWeight.w600)),
                subtitle: Text('Próxima data estimada: $dateLabel',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
                trailing: Text(formatMoney(transaction.amount),
                    style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ));
        }),
      const SizedBox(height: 4),
      const Text(
          'Estimativa baseada no dia da última data cadastrada. O app não cria lançamentos nem envia lembretes.',
          style: TextStyle(color: AppColors.muted, fontSize: 11)),
    ]);
  }
}

class _MonthlyFlowChart extends StatelessWidget {
  const _MonthlyFlowChart({required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthNames = [
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez'
    ];
    final months = List.generate(6, (index) {
      final date = DateTime(now.year, now.month - (5 - index), 1);
      double income = 0;
      double expenses = 0;
      for (final transaction in transactions) {
        final parts = transaction.date.split('/');
        if (parts.length != 3) continue;
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day == null || month == null || year == null) continue;
        if (year == date.year && month == date.month) {
          if (transaction.income) {
            income += transaction.amount;
          } else {
            expenses += transaction.amount;
          }
        }
      }
      return (
        label: monthNames[date.month - 1],
        income: income,
        expenses: expenses
      );
    });
    final maximum = months.fold<double>(
        0,
        (value, month) => [value, month.income, month.expenses]
            .reduce((a, b) => a > b ? a : b));
    if (maximum == 0) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                  child: Text(
                      'Seu gráfico aparece aqui depois que você adicionar movimentações.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.5)))));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
        child: Column(children: [
          SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: months
                  .map((month) => Expanded(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                            SizedBox(
                                height: 86,
                                child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      _FlowBar(
                                          value: month.income,
                                          maximum: maximum,
                                          color: AppColors.emerald),
                                      const SizedBox(width: 4),
                                      _FlowBar(
                                          value: month.expenses,
                                          maximum: maximum,
                                          color: const Color(0xFFE4A96B)),
                                    ])),
                            const SizedBox(height: 7),
                            Text(month.label,
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 10)),
                          ])))
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _FlowLegend(color: AppColors.emerald, label: 'Receitas'),
            SizedBox(width: 18),
            _FlowLegend(color: Color(0xFFE4A96B), label: 'Despesas'),
          ]),
        ]),
      ),
    );
  }
}

class _FlowBar extends StatelessWidget {
  const _FlowBar(
      {required this.value, required this.maximum, required this.color});
  final double value, maximum;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      width: 9,
      height: value == 0 ? 2 : (value / maximum * 82).clamp(3, 82),
      decoration: BoxDecoration(
          color: value == 0 ? color.withValues(alpha: .16) : color,
          borderRadius: BorderRadius.circular(5)));
}

class _FlowLegend extends StatelessWidget {
  const _FlowLegend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10))
      ]);
}

class _Metric extends StatelessWidget {
  const _Metric(
      {required this.label,
      required this.value,
      required this.visible,
      required this.color});
  final String label;
  final double value;
  final bool visible;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 4),
        Text(visible ? formatMoney(value) : 'R\$ ••••',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w600, fontSize: 13))
      ]);
}

class _QuickCard extends StatelessWidget {
  const _QuickCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(15),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 12),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 5),
            Text(value,
                style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 16))
          ])));
}
