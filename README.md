# MediCare

**English** · [Português](#português)

![MediCare](docs/screenshots/capa.jpg)

MediCare is a personal health app built with **Flutter** and **Firebase**. It keeps appointments,
medication, exam results and health readings in one place. A ready-made **demo account** lets
anyone try it without signing up.

## Features

- **Appointments**: book in 4 steps (specialty → doctor → day → time), reschedule or cancel, with a reminder 2 hours before.
- **Medication**: daily plan, mark doses as taken, 7-day adherence and a notification at each dose time.
- **Exams**: results by category, with reference ranges and the report.
- **Health readings**: blood pressure, glucose, heart rate and weight (with BMI), with 7/30/90-day charts and a normal/warning/high label.
- **Home**: next appointment, today's doses, latest readings and the latest exam.
- **Account**: email/password sign-up, password reset and a demo account with sample data (deleted on sign-out).

## Screenshots

| Sign-in | Home | Book appointment |
| :---: | :---: | :---: |
| ![](docs/screenshots/01-entrada.jpg) | ![](docs/screenshots/02-inicio.jpg) | ![](docs/screenshots/03-marcar-consulta.jpg) |
| **Medication** | **Health readings** | **Exam** |
| ![](docs/screenshots/04-medicacao.jpg) | ![](docs/screenshots/05-indicadores.jpg) | ![](docs/screenshots/06-exame.jpg) |

## Getting started

**Requirements:** [Flutter](https://docs.flutter.dev/get-started/install) 3.41+ (Dart 3.11+), plus an Android device/emulator or Chrome.

```bash
git clone https://github.com/Nehru-Portfolio/medicare.git
cd medicare
flutter pub get
flutter run              # Android device or emulator
flutter run -d chrome    # web
```

The app is already connected to a Firebase project, so it works straight away.
Scheduled notifications only work on Android/iOS; everything else also works on the web.

### Use your own Firebase project (optional)

1. Create a project in the [Firebase console](https://console.firebase.google.com).
2. **Authentication** → enable **Email/Password** and **Anonymous** (used by the demo account).
3. **Firestore Database** → create a database.
4. Install the CLIs and connect the app:

   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure --project=<your-project-id> --platforms=android,web
   firebase use <your-project-id>
   firebase deploy --only firestore:rules
   ```

   This regenerates `lib/firebase_options.dart` and `android/app/google-services.json`,
   and publishes the rules in `firestore.rules` (each user can only access their own data).

## How to use

1. On the sign-in screen, tap **Experimentar a demo** (Try the demo) to get an account filled with sample data, or create your own account.
2. Use the bottom bar to move between **Início** (Home), **Consultas** (Appointments), **Medicação** (Medication), **Exames** (Exams) and **Saúde** (Health).
3. Use the floating button to book an appointment (**Marcar consulta**), add a medication (**Adicionar**) or log a reading (**Registar**).
4. Tap your avatar on the Home screen to open the **Profile**: edit your health data, test notifications, reset the demo data or sign out.

> The app interface is in Portuguese.

## Tests and builds

```bash
flutter test            # unit and widget tests
flutter build apk       # Android APK
flutter build web       # web version (build/web)
```

## Tech stack

Flutter · Dart · Riverpod (state) · Firebase Auth · Cloud Firestore · fl_chart (charts) ·
flutter_local_notifications (reminders).

```
lib/
  domain/     # models and pure health rules (no Flutter)
  data/       # Repository<T> interface, Firestore implementation, demo data
  services/   # authentication and notifications
  state/      # Riverpod providers
  features/   # screens: auth, home, appointments, medications, exams, indicators, profile
test/         # domain and widget tests
```

Screens only depend on the `Repository<T>` interface: Firestore in production, an in-memory version in tests.

## Disclaimer

Health labels are for demonstration only and do not replace advice from a health professional.

---

## Português

[English](#medicare) · **Português**

O MediCare é uma app de saúde pessoal feita com **Flutter** e **Firebase**. Junta consultas,
medicação, resultados de exames e indicadores de saúde num só lugar. Tem uma **conta de
demonstração** já preenchida, para experimentar sem registo.

## Funcionalidades

- **Consultas**: marcação em 4 passos (especialidade → médico → dia → horário), remarcar ou cancelar, com lembrete 2 horas antes.
- **Medicação**: plano diário, marcar tomas, adesão dos últimos 7 dias e notificação à hora de cada toma.
- **Exames**: resultados por categoria, com valores de referência e relatório.
- **Indicadores**: tensão arterial, glicemia, frequência cardíaca e peso (com IMC), com gráficos de 7/30/90 dias e classificação normal/atenção/alto.
- **Início**: próxima consulta, tomas de hoje, últimos indicadores e último exame.
- **Conta**: registo com email e palavra-passe, recuperação da palavra-passe e conta demo com dados fictícios (apagada ao sair).

## Como instalar

**Requisitos:** [Flutter](https://docs.flutter.dev/get-started/install) 3.41+ (Dart 3.11+) e um telemóvel/emulador Android ou o Chrome.

```bash
git clone https://github.com/Nehru-Portfolio/medicare.git
cd medicare
flutter pub get
flutter run              # telemóvel ou emulador Android
flutter run -d chrome    # web
```

A app já vem ligada a um projeto Firebase, por isso funciona logo.
As notificações agendadas só funcionam em Android/iOS; o resto também funciona na web.

### Usar o teu próprio projeto Firebase (opcional)

1. Cria um projeto na [consola do Firebase](https://console.firebase.google.com).
2. **Authentication** → ativa **Email/Password** e **Anonymous** (usado pela conta demo).
3. **Firestore Database** → cria a base de dados.
4. Instala as ferramentas e liga a app:

   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure --project=<id-do-projeto> --platforms=android,web
   firebase use <id-do-projeto>
   firebase deploy --only firestore:rules
   ```

   Isto gera de novo `lib/firebase_options.dart` e `android/app/google-services.json`
   e publica as regras de `firestore.rules` (cada utilizador só acede aos seus dados).

## Como usar

1. No ecrã de entrada, toca em **Experimentar a demo** para entrar com dados de exemplo, ou cria a tua conta.
2. Usa a barra de baixo para ir a **Início**, **Consultas**, **Medicação**, **Exames** e **Saúde**.
3. Usa o botão flutuante para marcar uma consulta (**Marcar consulta**), adicionar um medicamento (**Adicionar**) ou registar uma medição (**Registar**).
4. Toca no teu avatar no Início para abrir o **Perfil**: editar os dados de saúde, testar notificações, repor a demo ou terminar sessão.

## Testes e builds

```bash
flutter test            # testes unitários e de widgets
flutter build apk       # APK Android
flutter build web       # versão web (build/web)
```

## Tecnologias

Flutter · Dart · Riverpod (estado) · Firebase Auth · Cloud Firestore · fl_chart (gráficos) ·
flutter_local_notifications (lembretes). A estrutura do código está descrita na secção em inglês.

## Aviso

As classificações de saúde servem apenas para demonstração e não substituem a avaliação de um profissional de saúde.
