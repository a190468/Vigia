#!/bin/sh
# Baixa o main do GitHub, compila e instala em Aplicativos.
# Não altera os arquivos nem o branch desta pasta.
set -eu

cd "$(dirname "$0")"
DEST="${NETSCANNER_DEST:-/Applications}/NetScanner.app"
BIN="$DEST/Contents/MacOS/NetScanner"
SOURCE="$(pwd)/.build/main"

git fetch --quiet origin main
COMMIT="$(git rev-parse --short=7 FETCH_HEAD)"
if [ "$(plutil -extract NetScannerCommit raw "$DEST/Contents/Info.plist" 2>/dev/null)" = "$COMMIT" ]; then
    echo "O NetScanner já está atualizado ($COMMIT)."
    exit 0
fi

# Outra cópia aberta usaria as mesmas configurações ao mesmo tempo.
OTHERS="$(ps -axo comm= | grep '/NetScanner\.app/Contents/MacOS/NetScanner$' | grep -vxF "$BIN" || true)"
if [ -n "$OTHERS" ]; then
    printf 'Saia desta outra cópia do NetScanner e rode de novo:\n%s\n' "$OTHERS" >&2
    exit 1
fi

echo "Compilando $COMMIT..."
mkdir -p "$SOURCE"
# Troca o código e mantém só o cache de compilação.
find "$SOURCE" -mindepth 1 -maxdepth 1 ! -name .build -exec rm -rf {} +
git archive FETCH_HEAD | tar -x -C "$SOURCE"
if ! NETSCANNER_COMMIT="$COMMIT" "$SOURCE/build-app.sh" > .build/atualizar.log 2>&1; then
    grep -E "error:" .build/atualizar.log | tail -10 >&2 || true
    echo "A compilação falhou; o app instalado não foi alterado." >&2
    exit 1
fi
codesign --verify --strict "$SOURCE/build/NetScanner.app"

# Move antes de trocar: nunca deixa um app pela metade em Aplicativos nem uma segunda cópia na pasta de compilação.
NEW="$DEST.novo"
rm -rf "$NEW"
mv "$SOURCE/build/NetScanner.app" "$NEW"

pids() { ps -axo pid=,comm= | awk -v bin="$BIN" '{ pid = $1; sub(/^ *[0-9]+ /, ""); if ($0 == bin) print pid }'; }
for pid in $(pids); do kill "$pid"; done
tries=0
while [ -n "$(pids)" ]; do
    tries=$((tries + 1))
    if [ "$tries" -gt 20 ]; then
        rm -rf "$NEW"
        echo "O NetScanner não fechou. Saia dele pelo menu e rode de novo." >&2
        exit 1
    fi
    sleep 0.5
done

rm -rf "$DEST"
mv "$NEW" "$DEST"
[ -n "${NETSCANNER_NO_OPEN:-}" ] || open "$DEST"
echo "NetScanner $COMMIT instalado em $DEST."
