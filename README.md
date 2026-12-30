# SV Finanças

MVP mobile em Flutter/Dart para registro manual e acompanhamento de finanças pessoais. A marca usa a sigla SV em vez de Money Mind.

## Executar

Requer Flutter estável instalado.

```sh
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://SEU-PROJETO.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=SUA_CHAVE_PUBLICAVEL
```

O cadastro de conta envia a confirmação para `com.svfinancas.app://login-callback/`.
Adicione exatamente essa URL em Supabase → Authentication → URL Configuration → Redirect URLs.
O Android e o iOS registram esse esquema para abrir o app a partir do e-mail.

## Estado do MVP

- Dashboard e navegação inferior para início, movimentos, SV IA, planejamento e perfil.
- Cadastro manual de receitas e despesas com categorias, data e recorrência.
- Persistência local protegida para movimentações, categorias personalizadas e metas, por meio do armazenamento seguro nativo.
- Despesas mensais recorrentes: cria ocorrências vencidas ao abrir/retomar o app e agenda lembretes locais três dias antes às 9h.
- Ocultação visual dos valores na tela inicial.
- Estados vazios explícitos: nenhum dado financeiro é preenchido ou apresentado como dado real.
- Insight local determinístico que informa a soma de entradas menos saídas registradas. Não é um modelo de IA nem uma previsão.
- Tema visual baseado em azul-marinho, esmeralda e superfícies claras.

## Limites atuais

Não há autenticação, sincronização, API de IA, painel administrativo, assinatura ou conexão bancária. Os dados são protegidos localmente pelo cofre seguro do sistema e não são sincronizados nem recuperáveis em outro aparelho. Os atalhos correspondentes avisam quando a função depende de configuração futura. Não introduza credenciais ou chaves no cliente Flutter.

Lembretes usam a permissão de notificações do sistema e alarmes Android inexatos; o sistema pode atrasar a entrega. Ocorrências financeiras vencidas são criadas quando o app abre ou volta ao primeiro plano, não por um serviço de execução contínua em segundo plano.

## Próxima arquitetura

1. Adicionar camadas de domínio, repositórios e serviços com testes unitários.
2. Definir backend PostgreSQL com isolamento por usuário, autenticação e políticas de acesso; guardar comprovantes em armazenamento privado com URLs temporárias.
3. Integrar IA somente por backend, enviando o mínimo autorizado, com contexto rastreável e premissas explícitas.
4. Integrar Open Finance por provedor autorizado e consentimento revogável; nunca receber ou armazenar credenciais bancárias.
5. Implementar exportação e exclusão de dados, trilha de eventos de segurança, política de privacidade e revisão regulatória/LGPD.
6. Adicionar metas, simuladores, notificações, assinaturas de loja e painel administrativo com métricas agregadas.

## Testes

`flutter test` executa o teste de widget inicial. A execução depende da instalação funcional do SDK Flutter no ambiente.
