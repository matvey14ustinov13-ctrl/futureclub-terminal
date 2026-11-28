#!/bin/bash
# Сборка IPA утилиты FutureClub Terminal.
# Требования: macOS + Xcode (xcodebuild). Linux/Windows не подходят.

set -euo pipefail

SRCROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$SRCROOT_DIR/FutureClubTerminal.xcodeproj"
SCHEME="FutureClubTerminal"
CONFIG="Release"
ARCHIVE_PATH="$SRCROOT_DIR/build/FutureClubTerminal.xcarchive"
EXPORT_PATH="$SRCROOT_DIR/build"

echo "==> Архивация FutureClubTerminal (${CONFIG})..."
xcodebuild \
	-project "$PROJECT" \
	-scheme "$SCHEME" \
	-configuration "$CONFIG" \
	-destination "generic/platform=iOS" \
	archive \
	-archivePath "$ARCHIVE_PATH"

echo "==> Экспорт IPA (ad-hoc)..."
xcodebuild \
	-exportArchive \
	-archivePath "$ARCHIVE_PATH" \
	-exportPath "$EXPORT_PATH" \
	-exportOptionsPlist "$SRCROOT_DIR/scripts/ExportOptions.plist"

echo "==> Готово: $EXPORT_PATH/FutureClubTerminal.ipa"
