import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sv_financas/main.dart';
import 'package:sv_financas/models/transaction.dart';

void main() {
  test('calcula próxima recorrência mensal em meses curtos', () {
    final due = nextMonthlyOccurrence('31/01/2026', from: DateTime(2026, 2, 1));
    expect(due, DateTime(2026, 2, 28));
  });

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

  testWidgets('permite adicionar categoria personalizada', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Movimentos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar categoria'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Nome da categoria'), 'Pets');
    await tester.tap(find.text('Adicionar').last);
    await tester.pumpAndSettle();

    expect(find.text('Pets'), findsOneWidget);
  });

  testWidgets('mostra exportação CSV no perfil', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar meus dados'));
    await tester.pumpAndSettle();

    expect(find.text('Exportar movimentações'), findsOneWidget);
    expect(find.textContaining('descricao,categoria,valor'), findsOneWidget);
    expect(find.text('Copiar CSV'), findsOneWidget);
  });

  testWidgets('alterna entre tema claro e noturno pelo perfil', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
  });

  testWidgets('filtra movimentações por tipo', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Movimentos'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Descrição'), 'Pagamento');
    await tester.enterText(
        find.widgetWithText(TextField, 'Valor (R\$)'), '500');
    await tester.tap(find.text('Receita'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Descrição'), 'Almoço');
    await tester.enterText(find.widgetWithText(TextField, 'Valor (R\$)'), '35');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Receitas'));
    await tester.pumpAndSettle();
    expect(find.text('Pagamento'), findsOneWidget);
    expect(find.text('Almoço'), findsNothing);
  });

  testWidgets('mostra o fluxo mensal após registrar uma movimentação',
      (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Movimentos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Descrição'), 'Compra');
    await tester.enterText(find.widgetWithText(TextField, 'Valor (R\$)'), '80');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();

    expect(find.text('Fluxo do mês'), findsOneWidget);
    expect(find.text('Despesas'), findsOneWidget);
  });

  testWidgets('permite definir orçamento mensal por categoria', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Planos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Definir orçamento'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Definir orçamento'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Limite mensal (R\$)'), '1000');
    await tester.tap(find.text('Salvar').last);
    await tester.pumpAndSettle();

    expect(find.text('Moradia'), findsOneWidget);
    expect(find.textContaining('de R\$ 1000,00 usados'), findsOneWidget);
  });

  testWidgets('mostra próxima recorrência estimada no Início', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Movimentos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Descrição'), 'Internet');
    await tester.enterText(find.widgetWithText(TextField, 'Valor (R\$)'), '99');
    await tester.tap(find.text('Repetir todo mês'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Próximas recorrências'), 220,
        scrollable: find.byType(Scrollable).first);

    expect(find.text('Próximas recorrências'), findsOneWidget);
    expect(find.text('Internet'), findsWidgets);
    expect(find.textContaining('Próxima data estimada:'), findsOneWidget);
  });

  testWidgets('personaliza a saudação com o nome informado', (tester) async {
    await tester.pumpWidget(const SVFinancasApp());
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar meu nome'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Nome para exibir'), 'Ana');
    await tester.tap(find.text('Salvar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana!'), findsOneWidget);
  });
}
