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
      required this.showBalance,
      required this.onToggleBalance,
      required this.onViewMovements});
  final List<Transaction> transactions;
  final double income, expenses;
  final bool showBalance;
  final VoidCallback onToggleBalance, onViewMovements;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(DateTime.now().toLocal().toString().substring(0, 10),
              style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1)),
          const SizedBox(height: 5),
          const Text('Seu dinheiro, com clareza.',
              style: TextStyle(
                  color: AppColors.ink,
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
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Center(
                      child: Text(
                          transactions.isEmpty
                              ? 'Seu gráfico aparece aqui depois que você adicionar movimentações.'
                              : 'Registre movimentações para acompanhar o fluxo do mês.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                              height: 1.5))))),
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
