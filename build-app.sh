#!/bin/sh
set -eu

cd "$(dirname "$0")"
mkdir -p .build/clang-module-cache
CLANG_MODULE_CACHE_PATH="$(pwd)/.build/clang-module-cache" swift build --disable-sandbox --cache-path .build/cache --manifest-cache local --scratch-path .build
# O atualizar.sh das versões chamadas NetScanner define NETSCANNER_COMMIT e procura o app com o nome antigo.
# Depois de aberto, o próprio app muda o nome do arquivo (veja --renomear no atualizar.sh).
NAME=Vigia
if [ -n "${NETSCANNER_COMMIT:-}" ]; then
    NAME=NetScanner
    VIGIA_COMMIT="$NETSCANNER_COMMIT"
fi
APP="$(pwd)/build/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/out/Products/Debug/NetScanner "$APP/Contents/MacOS/Vigia"
cp AppInfo.plist "$APP/Contents/Info.plist"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R .build/out/Products/Debug/NetScanner_NetScanner.bundle "$APP/Contents/Resources/NetScanner_NetScanner.bundle"

# O app verifica e instala atualizações com este script.
cp atualizar.sh "$APP/Contents/Resources/atualizar.sh"

# Commit mostrado na tela Sobre; "+" indica alterações ainda não commitadas.
if [ -z "${VIGIA_COMMIT:-}" ] && VIGIA_COMMIT="$(git rev-parse --short=7 HEAD 2>/dev/null)"; then
    [ -z "$(git status --porcelain -- Sources Package.swift AppInfo.plist build-app.sh)" ] || VIGIA_COMMIT="$VIGIA_COMMIT+"
fi
if [ -n "${VIGIA_COMMIT:-}" ]; then
    plutil -insert NetScannerCommit -string "$VIGIA_COMMIT" "$APP/Contents/Info.plist"
fi

# Assinar sempre com o mesmo certificado mantém a identidade do app entre versões.
# O macOS usa essa identidade para lembrar permissões, como a de rede local.
IDENTITY="$(security find-identity -v -p codesigning | awk '/"Apple Development:/ { print $2; exit }')"
if [ -z "$IDENTITY" ]; then
    echo "Aviso: sem certificado Apple Development; o macOS pode pedir as permissões de novo a cada versão." >&2
    IDENTITY=-
fi
codesign --force --sign "$IDENTITY" "$APP"
printf 'Built %s\n' "$APP"
