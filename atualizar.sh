#!/bin/sh
# Baixa o main do GitHub, compila e instala em Aplicativos.
# O app leva uma cópia deste script e o usa para verificar e instalar atualizações.
#
#   atualizar.sh              instala a versão mais nova
#   atualizar.sh --verificar  só mostra o commit mais novo, ou nada se já estiver instalado
#
# O acesso ao repositório privado é o do git desta máquina. Nenhuma credencial fica aqui ou no app.
set -eu

REPO="${NETSCANNER_REPO:-https://github.com/a190468/NetScanner.git}"
DEST="${NETSCANNER_DEST:-/Applications}/NetScanner.app"
BIN="$DEST/Contents/MacOS/NetScanner"
# Fora da pasta do projeto: o macOS pediria permissão para o app ler Transferências.
WORK="${NETSCANNER_WORK:-$HOME/Library/Caches/com.a190468.NetScanner.atualizacao}"
SOURCE="$WORK/main"

# Aberto pelo Finder, o app não recebe o PATH do Terminal. Usa o mesmo git, que já tem acesso ao repositório.
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Sem as ferramentas, chamar o git faria o macOS abrir uma janela oferecendo a instalação.
if ! xcode-select -p > /dev/null 2>&1; then
    echo "Faltam as ferramentas de linha de comando do Xcode." >&2
    exit 1
fi

# Nunca pede senha e desiste de uma conexão parada.
export GIT_TERMINAL_PROMPT=0
remote_git() { git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 "$@"; }

INSTALLED="$(plutil -extract NetScannerCommit raw "$DEST/Contents/Info.plist" 2>/dev/null || true)"

if [ "${1:-}" = "--verificar" ]; then
    REF="$(remote_git ls-remote --exit-code "$REPO" refs/heads/main)"
    COMMIT="$(printf '%s' "$REF" | cut -c1-7)"
    [ "$COMMIT" = "$INSTALLED" ] || echo "$COMMIT"
    exit 0
fi

mkdir -p "$SOURCE"
git init --quiet --bare "$WORK/repo.git"
remote_git -C "$WORK/repo.git" fetch --quiet --depth 1 "$REPO" refs/heads/main
COMMIT="$(git -C "$WORK/repo.git" rev-parse FETCH_HEAD | cut -c1-7)"
if [ "$INSTALLED" = "$COMMIT" ]; then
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
# Troca o código e mantém só o cache de compilação.
find "$SOURCE" -mindepth 1 -maxdepth 1 ! -name .build -exec rm -rf {} +
git -C "$WORK/repo.git" archive --output="$WORK/main.tar" FETCH_HEAD
tar -x -f "$WORK/main.tar" -C "$SOURCE"
rm -f "$WORK/main.tar"
if ! NETSCANNER_COMMIT="$COMMIT" "$SOURCE/build-app.sh" > "$WORK/compilacao.log" 2>&1; then
    grep -E "error:" "$WORK/compilacao.log" | tail -10 >&2 || true
    echo "A compilação falhou; o app instalado não foi alterado." >&2
    exit 1
fi
codesign --verify --strict "$SOURCE/build/NetScanner.app"

# A troca é feita com o app ainda aberto: se falhar, ele continua funcionando como estava.
NEW="$DEST.novo"
OLD="$DEST.antigo"
rm -rf "$NEW" "$OLD"
mv "$SOURCE/build/NetScanner.app" "$NEW"
[ ! -e "$DEST" ] || mv "$DEST" "$OLD"
if ! mv "$NEW" "$DEST"; then
    [ ! -e "$OLD" ] || mv "$OLD" "$DEST"
    rm -rf "$NEW"
    echo "Não foi possível trocar o app; a versão anterior foi mantida." >&2
    exit 1
fi

pids() { ps -axo pid=,comm= | awk -v bin="$BIN" '{ pid = $1; sub(/^ *[0-9]+ /, ""); if ($0 == bin) print pid }'; }
for pid in $(pids); do kill "$pid" || true; done
tries=0
while [ -n "$(pids)" ]; do
    tries=$((tries + 1))
    if [ "$tries" -gt 20 ]; then
        echo "NetScanner $COMMIT instalado, mas o app aberto não fechou. Saia dele pelo menu e abra de novo." >&2
        exit 1
    fi
    sleep 0.5
done

rm -rf "$OLD"
[ -n "${NETSCANNER_NO_OPEN:-}" ] || open "$DEST"
echo "NetScanner $COMMIT instalado em $DEST."
