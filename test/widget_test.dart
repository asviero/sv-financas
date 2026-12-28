import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sv_financas/main.dart';

void main() {
  testWidgets('abre o dashboard sem inventar dados financeiros', (
    tester,
  ) async {
    await tester.pumpWidget(const SVFinancasApp());

    expect(find.text('SV Finanças'), findsOneWidget);
    expect(find.text('R\$ 0,00'), findsWidgets);
    expect(find.text('0 registros'), findsOneWidget);
  });

  testWidgets('permite registrar uma despesa manual', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Movimentos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Descrição'),
      'Conta de luz',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Valor (R\$)'),
      '120',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Conta de luz'), findsOneWidget);
    expect(find.textContaining('120,00'), findsWidgets);
  });

  testWidgets('permite criar uma meta e adicionar progresso', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Planos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar nova meta'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Nome da meta'), 'Reserva');
    await tester.enterText(
        find.widgetWithText(TextField, 'Valor desejado (R\$)'), '1000');
    await tester.enterText(
        find.widgetWithText(TextField, 'Já guardado (R\$)'), '100');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Reserva'), findsOneWidget);
    expect(find.textContaining('10%'), findsOneWidget);
  });
}
