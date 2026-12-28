import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
          ...[
            ('Preferências', Icons.tune),
            ('Privacidade e segurança', Icons.shield_outlined),
            ('Exportar meus dados', Icons.download_outlined),
            ('Sobre SV Finanças', Icons.info_outline),
          ].map((item) => Card(
              child: ListTile(
                  leading: Icon(item.$2, color: AppColors.emerald),
                  title: Text(item.$1),
                  trailing:
                      const Icon(Icons.chevron_right, color: AppColors.muted),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(
                          '${item.$1}: disponível quando a conta estiver configurada.')))))),
          const SizedBox(height: 16),
          const Text('SV Finanças · versão MVP 0.1',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      );
}
