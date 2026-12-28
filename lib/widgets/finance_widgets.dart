import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile(
      {super.key, required this.transaction, this.onEdit, this.onDelete});
  final Transaction transaction;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: transaction.income
                ? const Color(0xFFE8F6F1)
                : const Color(0xFFFFF2E7),
            child: Icon(
              transaction.income
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              color: transaction.income
                  ? AppColors.emerald
                  : const Color(0xFFD48743),
              size: 19,
            ),
          ),
          title: Text(transaction.title,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: AppColors.ink)),
          subtitle: Text(
            '${transaction.category}${transaction.recurring ? ' · recorrente' : ''} · ${transaction.date}',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(
                '${transaction.income ? '+' : '−'} ${formatMoney(transaction.amount)}',
                style: TextStyle(
                    color:
                        transaction.income ? AppColors.emerald : AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (context) => [
                        if (onEdit != null)
                          const PopupMenuItem(
                              value: 'edit', child: Text('Editar')),
                        if (onDelete != null)
                          const PopupMenuItem(
                              value: 'delete', child: Text('Excluir'))
                      ]),
          ]),
        ),
      );
}

class FinanceInsightCard extends StatelessWidget {
  const FinanceInsightCard(
      {super.key, required this.transactions, required this.balance});
  final List<Transaction> transactions;
  final double balance;

  @override
  Widget build(BuildContext context) {
    final text = transactions.isEmpty
        ? 'Adicione movimentações para que a SV IA identifique padrões com mais contexto.'
        : 'Com base nos ${transactions.length} registros locais, entradas menos saídas somam ${formatMoney(balance)}. Esta é uma visão parcial dos dados cadastrados, não uma previsão.';
    return Card(
      color: const Color(0xFFECF7F3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.emerald, size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Um olhar sobre seu mês',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                  const SizedBox(height: 5),
                  Text(text,
                      style: const TextStyle(
                          color: Color(0xFF526878), fontSize: 12, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
