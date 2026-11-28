# FutureClub Terminal — iOS утилита

Полноценный терминал, работающий на iOS, с выходом из песочницы и правами на
чтение/запись/создание путей (r/w). Задача утилиты — предоставить пользователю
удобный shell-подобный доступ, аналогичный Linux-терминалу.

## Требования

- macOS + Xcode 15+ (iOS 18 SDK).
- Apple Developer account (для подписывания).
- Для sideloading: provisioning profile (Ad-hoc) или enterprise signing.

## Структура

```text
ios_utility/
├── FutureClubTerminal.xcodeproj/
│   └── project.pbxproj
├── FutureClubTerminal.entitlements
├── Info.plist
├── Sources/
│   ├── App.swift
│   ├── ContentView.swift
│   ├── TerminalView.swift
│   └── TerminalRunner.swift
└── scripts/
    ├── build.sh
    └── ExportOptions.plist
```

## Сборка IPA

Локально (только macOS + Xcode):

```bash
cd ios_utility
chmod +x scripts/build.sh
./scripts/build.sh
```

Результат: `ios_utility/build/FutureClubTerminal.ipa`

Сборка выполняется через `xcodebuild archive` + `xcodebuild -exportArchive`
(метод `ad-hoc`).

## Сборка через GitHub Actions (без локального Mac)

Workflow: `.github/workflows/ios-build-ipa.yml` (runs-on: `macos-15`).

Требуются secrets репозитория:
- `IOS_TEAM_ID` — Team ID Apple;
- `IOS_PROVISIONING_PROFILE_NAME` — имя provisioning profile (ad-hoc/development);
- `IOS_PROVISIONING_PROFILE_BASE64` — base64 provisioning profile;
- `IOS_BUILD_CERTIFICATE_BASE64` — base64 p12-сертификата;
- `IOS_P12_PASSWORD` — пароль от p12.

Запуск: **Actions → Build FutureClub Terminal IPA → Run workflow**.

## Подпись и распространение

- **Ad-hoc signing** — для sideloading на личные устройства разработчика.
- **Enterprise signing** — для распространения «любому человеку» через прямую
  загрузку IPA + sideloading (AltStore, Sideloadly, официальные enterprise-каналы).

Для Ad-hoc: в Xcode указать provisioning profile (development/ad-hoc) и собрать
с `CODE_SIGN_STYLE = Manual`.

## Особенности

- `FutureClubTerminal.entitlements` — `com.apple.security.app-sandbox = false`
  (выход из песочницы) + доступ к общим файловым папкам.
- `TerminalRunner` выполняет команды через `/bin/sh -c` с рабочей директорией
  внутри файловой системы приложения (r/w, создание путей).
- Версия iOS: `IPHONEOS_DEPLOYMENT_TARGET = 18.0`.

## Ограничения

- Расширенные права (полный доступ к файловой системе устройства) требуют
  enterprise-подписи.
- Сборка IPA выполняется только на macOS (Xcode).
