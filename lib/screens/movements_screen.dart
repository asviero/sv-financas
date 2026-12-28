import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../widgets/finance_widgets.dart';

class MovementsScreen extends StatefulWidget {
  const MovementsScreen(
      {super.key,
      required this.transactions,
      required this.income,
      required this.expenses,
      required this.onEdit,
      required this.onDelete});
  final List<Transaction> transactions;
  final double income, expenses;
  final ValueChanged<Transaction> onEdit;
  final ValueChanged<Transaction> onDelete;
  @override
  State<MovementsScreen> createState() => _MovementsScreenState();
}

class _MovementsScreenState extends State<MovementsScreen> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.transactions
        .where((t) =>
            t.title.toLowerCase().contains(search.toLowerCase()) ||
            t.category.toLowerCase().contains(search.toLowerCase()))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
      children: [
        const Text('Movimentações',
            style: TextStyle(
                color: AppColors.ink,
                fontSize: 24,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        const Text('Seus registros em um só lugar',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 18),
        Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: AppColors.navy, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Expanded(
                  child: _Total(
                      label: 'Entradas',
                      amount: widget.income,
                      positive: true)),
              Expanded(
                  child: _Total(
                      label: 'Saídas',
                      amount: widget.expenses,
                      positive: false))
            ])),
        const SizedBox(height: 15),
        TextField(
            onChanged: (value) => setState(() => search = value),
            decoration: InputDecoration(
                hintText: 'Buscar movimentações',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none))),
        const SizedBox(height: 16),
        const Text('MOVIMENTAÇÕES',
            style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Nenhuma movimentação encontrada.',
                  style: TextStyle(color: AppColors.muted)))
        else
          ...filtered.map((t) => TransactionTile(
              transaction: t,
              onEdit: () => widget.onEdit(t),
              onDelete: () => widget.onDelete(t))),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(
      {required this.label, required this.amount, required this.positive});
  final String label;
  final double amount;
  final bool positive;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 5),
        Text(formatMoney(amount),
            style: TextStyle(
                color: positive
                    ? const Color(0xFF72E2B8)
                    : const Color(0xFFFFC58A),
                fontWeight: FontWeight.w700))
      ]);
}
