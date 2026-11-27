# MediCare

App mobile de saúde em **Flutter**: marcação de consultas, lembretes de medicação com notificações,
histórico de exames e indicadores de saúde com gráficos.

**Demo online:** https://medicare-nehru.web.app (botão "Experimentar a demo", sem registo)

![MediCare](docs/screenshots/capa.jpg)

> Ligada ao **Firebase** (projeto `medicare-nehru`): contas com email/palavra-passe, dados no
> Cloud Firestore e uma **conta de demonstração** (login anónimo) já preenchida com dados fictícios.

## Funcionalidades

- **Entrada**: iniciar sessão, criar conta, recuperar palavra-passe ou "Experimentar a demo".
- **Início**: próxima consulta, tomas de hoje (com progresso), últimos indicadores e último exame.
- **Consultas**: próximas e histórico. Marcação em 4 passos (especialidade → médico → dia → horário),
  com horários livres/ocupados, remarcação, cancelamento e lembrete 2 h antes.
- **Medicação**: plano diário com seletor de dia, marcar tomas, adesão nos últimos 7 dias,
  adicionar/editar medicamentos (dose, forma, horários, duração, cor) e **lembretes à hora de cada toma**.
- **Exames**: filtro por categoria e detalhe com valores, intervalos de referência e relatório.
- **Saúde**: tensão arterial, glicemia, frequência cardíaca e peso (com IMC). Gráfico de 7/30/90 dias,
  classificação (normal/atenção/alto), registo de novas medições e remoção com swipe.
- **Perfil**: dados de saúde editáveis, testar notificação, repor a demo e terminar sessão
  (a conta demo e os seus dados são apagados ao sair).
- Interface em português, tema claro/escuro automático e Material 3.
- Na web, a app aparece numa moldura de telemóvel. `?tab=0..4` abre logo um separador.

## Capturas

| Entrada | Início | Marcar consulta |
| :---: | :---: | :---: |
| ![](docs/screenshots/01-entrada.jpg) | ![](docs/screenshots/02-inicio.jpg) | ![](docs/screenshots/03-marcar-consulta.jpg) |
| **Medicação** | **Indicadores** | **Exame** |
| ![](docs/screenshots/04-medicacao.jpg) | ![](docs/screenshots/05-indicadores.jpg) | ![](docs/screenshots/06-exame.jpg) |

## Stack

Flutter 3.41 · Dart 3.11 · Riverpod 3 (estado) · fl_chart (gráficos) ·
flutter_local_notifications (lembretes agendados) · Firebase Auth · Cloud Firestore.

## Como correr

```bash
flutter pub get
flutter run              # no telemóvel/emulador Android ligado
flutter run -d chrome    # na web
flutter test             # testes
flutter build apk        # APK Android
```

As notificações agendadas só funcionam em **Android/iOS**. Na web, o resto da app funciona normalmente.

## Firebase

- **Authentication**: Email/Password e **Anónimo** (conta de demonstração).
- **Firestore** (`africa-south1`): `users/{uid}` (perfil) e `users/{uid}/{appointments|medications|dose_logs|exams|readings}`.
- **Regras** em `firestore.rules`: cada utilizador só acede aos seus dados.
- **Hosting**: a versão web publica-se a partir de `build/web`.

```bash
flutterfire configure --project=medicare-nehru --platforms=android,web   # gera lib/firebase_options.dart
firebase deploy --only firestore:rules                                   # publicar regras
flutter build web && firebase deploy --only hosting                      # publicar a versão web
```

## Arquitetura

```
lib/
  main.dart                 # arranque: datas pt_PT, armazenamento, notificações
  app.dart                  # MaterialApp, tema, localização, moldura web
  core/                     # tema e formatadores (datas, números)
  domain/                   # modelos e regras puras (sem Flutter): consultas, medicação, exames, indicadores
  data/
    repository.dart         # interface Repository<T> (fetchAll / upsert / delete)
    firestore_repository.dart  # implementação Firestore (users/{uid}/...)
    user_data_service.dart  # perfil, preencher/apagar dados da conta demo
    local_repository.dart   # implementação local (usada nos testes)
    seed_data.dart          # dados fictícios gerados em relação à data atual
    catalog.dart            # especialidades, médicos e horários
  services/
    auth_service.dart       # Firebase Auth (erros traduzidos)
    notification_service.dart  # lembretes de medicação e de consultas
  state/providers.dart      # Riverpod: repositórios, coleções e estado derivado
  shared/widgets.dart       # componentes reutilizáveis
  features/                 # ecrãs: auth (entrada), home, appointments, medications, exams, indicators, profile, shell
test/
  domain_test.dart          # regras de saúde, tomas/adesão, horários, JSON
  app_test.dart             # testes de widgets (navegação, marcar toma, marcar consulta)
```

Os ecrãs só conhecem a interface `Repository<T>`: em produção é o `FirestoreRepository`,
nos testes o `LocalRepository` com os dados de demonstração.

## Aviso

As classificações de saúde são indicativas e servem apenas para demonstração.
Não substituem a avaliação de um profissional de saúde.
