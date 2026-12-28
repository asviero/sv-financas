import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../widgets/finance_widgets.dart';

class AssistantScreen extends StatelessWidget {
  const AssistantScreen(
      {super.key,
      required this.transactions,
      required this.income,
      required this.expenses});
  final List<Transaction> transactions;
  final double income, expenses;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.navy, Color(0xFF214D61)]),
                  borderRadius: BorderRadius.circular(22)),
              child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome,
                        color: Color(0xFF61DBAE), size: 28),
                    SizedBox(height: 14),
                    Text('SV IA',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text('Insights claros para decisões mais conscientes.',
                        style: TextStyle(color: Colors.white70))
                  ])),
          const SizedBox(height: 20),
          const Text('O que posso analisar',
              style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 17)),
          const SizedBox(height: 12),
          FinanceInsightCard(
              transactions: transactions, balance: income - expenses),
          const SizedBox(height: 12),
          const _PromptCard(
              text: 'Onde estou gastando mais?', icon: Icons.pie_chart_outline),
          const _PromptCard(
              text: 'Como posso guardar mais?', icon: Icons.savings_outlined),
          const _PromptCard(
              text: 'Simular uma compra', icon: Icons.calculate_outlined),
          const SizedBox(height: 14),
          const Text(
              'As análises usam somente movimentações cadastradas neste dispositivo. Adicione mais registros para obter insights melhores.',
              style:
                  TextStyle(color: AppColors.muted, fontSize: 12, height: 1.5)),
        ],
      );
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.text, required this.icon});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
      child: ListTile(
          leading: Icon(icon, color: AppColors.emerald),
          title: Text(text,
              style:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          trailing: const Icon(Icons.arrow_forward_ios,
              size: 14, color: AppColors.muted),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'Conecte um provedor de IA para conversar com seus dados.')))));
}
