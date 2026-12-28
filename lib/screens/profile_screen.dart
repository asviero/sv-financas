import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('Perfil',
              style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          const Card(
              child: ListTile(
                  leading: CircleAvatar(
                      backgroundColor: AppColors.navy,
                      child: Text('SV', style: TextStyle(color: Colors.white))),
                  title: Text('Olá! 👋',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Perfil local · dados neste dispositivo'))),
          const SizedBox(height: 12),
          _ProfileOption(
              title: 'Preferências',
              icon: Icons.tune,
              onTap: () => _message(context,
                  'Preferências: disponível quando a conta estiver configurada.')),
          _ProfileOption(
              title: 'Privacidade e segurança',
              icon: Icons.shield_outlined,
              onTap: () => _message(context,
                  'Privacidade e segurança: disponível quando a conta estiver configurada.')),
          _ProfileOption(
              title: 'Exportar meus dados',
              icon: Icons.download_outlined,
              onTap: () => _export(context)),
          _ProfileOption(
              title: 'Sobre SV Finanças',
              icon: Icons.info_outline,
              onTap: () => _message(context, 'SV Finanças · versão MVP 0.1')),
          const SizedBox(height: 16),
          const Text('SV Finanças · versão MVP 0.1',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      );

  void _message(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _export(BuildContext context) async {
    final rows = <String>['descricao,categoria,valor,tipo,data,recorrente'];
    for (final transaction in transactions) {
      final description = '"${transaction.title.replaceAll('"', '""')}"';
      rows.add(
          '$description,${transaction.category},${transaction.amount.toStringAsFixed(2)},${transaction.income ? 'receita' : 'despesa'},${transaction.date},${transaction.recurring ? 'sim' : 'nao'}');
    }
    final csv = rows.join('\n');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exportar movimentações'),
        content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
                child: SelectableText(
                    transactions.isEmpty
                        ? 'Ainda não há movimentações para exportar.\n\n$csv'
                        : csv,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12)))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fechar')),
          FilledButton.icon(
              onPressed: transactions.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: csv));
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                        _message(context,
                            'CSV copiado para a área de transferência.');
                      }
                    },
              icon: const Icon(Icons.copy),
              label: const Text('Copiar CSV')),
        ],
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption(
      {required this.title, required this.icon, required this.onTap});
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
      child: ListTile(
          leading: Icon(icon, color: AppColors.emerald),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: onTap));
}
