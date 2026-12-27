#!/bin/sh
# Baixa o main do GitHub, compila e instala em Aplicativos.
# O app leva uma cópia deste script e o usa para verificar e instalar atualizações.
#
#   atualizar.sh              instala a versão mais nova
#   atualizar.sh --verificar  só mostra o commit mais novo, ou nada se já estiver instalado
#   atualizar.sh --renomear   transforma o NetScanner.app instalado em Vigia.app
#
# O acesso ao repositório privado é o do git desta máquina. Nenhuma credencial fica aqui ou no app.
set -eu

REPO="${VIGIA_REPO:-https://github.com/a190468/NetScanner.git}"
FOLDER="${VIGIA_DEST:-/Applications}"
DEST="$FOLDER/Vigia.app"
# Nome do app até a versão 0.2.0.
LEGACY="$FOLDER/NetScanner.app"
NEW="$DEST.novo"
OLD="$DEST.antigo"
# Fora da pasta do projeto: o macOS pediria permissão para o app ler Transferências.
WORK="${VIGIA_WORK:-$HOME/Library/Caches/com.a190468.NetScanner.atualizacao}"
SOURCE="$WORK/main"

# Aberto pelo Finder, o app não recebe o PATH do Terminal. Usa o mesmo git, que já tem acesso ao repositório.
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Processos do app instalado, com o nome novo ou o antigo.
pids() {
    ps -axo pid=,comm= | awk -v new="$DEST/" -v legacy="$LEGACY/" \
        '{ pid = $1; sub(/^ *[0-9]+ /, ""); if (index($0, new) == 1 || index($0, legacy) == 1) print pid }'
}

# Põe o app $1 no lugar do instalado. Se falhar, a versão anterior volta.
replace_with() {
    rm -rf "$OLD"
    if [ -e "$DEST" ] && ! mv "$DEST" "$OLD"; then return 1; fi
    if ! mv "$1" "$DEST"; then
        [ ! -e "$OLD" ] || mv "$OLD" "$DEST"
        echo "Não foi possível trocar o app; a versão anterior foi mantida." >&2
        return 1
    fi
}

# Fecha o app aberto, apaga as versões anteriores e abre a nova.
restart() {
    for pid in $(pids); do kill "$pid" || true; done
    tries=0
    while [ -n "$(pids)" ]; do
        tries=$((tries + 1))
        if [ "$tries" -gt 20 ]; then
            echo "O Vigia foi instalado, mas o app aberto não fechou. Saia dele pelo menu e abra de novo." >&2
            return 1
        fi
        sleep 0.5
    done
    rm -rf "$OLD" "$LEGACY"
    [ -n "${VIGIA_NO_OPEN:-}" ] || open "$DEST"
}

if [ "${1:-}" = "--renomear" ]; then
    [ -e "$LEGACY" ] || exit 0
    replace_with "$LEGACY"
    restart
    exit 0
fi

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
    echo "O Vigia já está atualizado ($COMMIT)."
    exit 0
fi

# Outra cópia aberta usaria as mesmas configurações ao mesmo tempo.
OTHERS="$(ps -axo comm= | grep -E '/(Vigia|NetScanner)\.app/Contents/MacOS/(Vigia|NetScanner)$' | grep -vF -e "$DEST/" -e "$LEGACY/" || true)"
if [ -n "$OTHERS" ]; then
    printf 'Saia desta outra cópia do app e rode de novo:\n%s\n' "$OTHERS" >&2
    exit 1
fi

echo "Compilando $COMMIT..."
# Troca o código e mantém só o cache de compilação.
find "$SOURCE" -mindepth 1 -maxdepth 1 ! -name .build -exec rm -rf {} +
git -C "$WORK/repo.git" archive --output="$WORK/main.tar" FETCH_HEAD
tar -x -f "$WORK/main.tar" -C "$SOURCE"
rm -f "$WORK/main.tar"
if ! VIGIA_COMMIT="$COMMIT" "$SOURCE/build-app.sh" > "$WORK/compilacao.log" 2>&1; then
    grep -E "error:" "$WORK/compilacao.log" | tail -10 >&2 || true
    echo "A compilação falhou; o app instalado não foi alterado." >&2
    exit 1
fi
codesign --verify --strict "$SOURCE/build/Vigia.app"

# A troca é feita com o app ainda aberto: se falhar, ele continua funcionando como estava.
rm -rf "$NEW"
mv "$SOURCE/build/Vigia.app" "$NEW"
if ! replace_with "$NEW"; then
    rm -rf "$NEW"
    exit 1
fi
restart
echo "Vigia $COMMIT instalado em $DEST."
