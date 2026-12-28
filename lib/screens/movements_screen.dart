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
  String typeFilter = 'Todas';
  String categoryFilter = 'Todas';
  DateTimeRange? dateRange;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.transactions
        .where((t) =>
            t.title.toLowerCase().contains(search.toLowerCase()) ||
            t.category.toLowerCase().contains(search.toLowerCase()))
        .where((t) =>
            typeFilter == 'Todas' ||
            (typeFilter == 'Receitas' ? t.income : !t.income))
        .where((t) => categoryFilter == 'Todas' || t.category == categoryFilter)
        .where((t) {
      if (dateRange == null) return true;
      final date = _parseDate(t.date);
      return date != null &&
          !date.isBefore(DateUtils.dateOnly(dateRange!.start)) &&
          !date.isAfter(DateUtils.dateOnly(dateRange!.end));
    }).toList();
    final categoryOptions = <String>{
      'Todas',
      ...widget.transactions.map((t) => t.category)
    }.toList();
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
        const SizedBox(height: 12),
        Wrap(
            spacing: 8,
            children: ['Todas', 'Receitas', 'Despesas']
                .map((option) => ChoiceChip(
                    label: Text(option),
                    selected: typeFilter == option,
                    onSelected: (_) => setState(() => typeFilter = option)))
                .toList()),
        OutlinedButton.icon(
          onPressed: _chooseDateRange,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(dateRange == null
              ? 'Filtrar por período'
              : '${_formatDate(dateRange!.start)} – ${_formatDate(dateRange!.end)}'),
        ),
        if (dateRange != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => dateRange = null),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Limpar período'),
            ),
          ),
        if (categoryOptions.length > 1)
          DropdownButtonFormField<String>(
            initialValue: categoryFilter,
            decoration: const InputDecoration(labelText: 'Categoria'),
            items: categoryOptions
                .map((option) =>
                    DropdownMenuItem(value: option, child: Text(option)))
                .toList(),
            onChanged: (value) =>
                setState(() => categoryFilter = value ?? 'Todas'),
          ),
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

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      initialDateRange: dateRange ??
          DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
    );
    if (range != null) setState(() => dateRange = range);
  }

  DateTime? _parseDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3) return DateTime.tryParse(value);
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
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
