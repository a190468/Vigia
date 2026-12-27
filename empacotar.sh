#!/bin/sh
# Monta o DMG para distribuição: app universal (Apple Silicon e Intel), sem as ferramentas de desenvolvimento.
# O resultado fica em build/dmg, com o código SHA-256 ao lado.
#
# Variáveis opcionais:
#   VIGIA_SIGN      identidade do codesign. Sem ela, a assinatura é local (ad hoc), sem nome nem e-mail.
#   VIGIA_NOTARY    perfil do notarytool no chaveiro. Com um certificado Developer ID, notariza o DMG.
#   VIGIA_FEED      endereço da Release mais nova; só muda em testes.
#   VIGIA_ID        identificador do app; só muda em testes.
#   VIGIA_VERSION   versão; só muda em testes.
#
# Com a conta paga da Apple, o perfil é criado uma vez, e a senha fica só no chaveiro:
#   xcrun notarytool store-credentials vigia
#   VIGIA_SIGN="Developer ID Application" VIGIA_NOTARY=vigia ./empacotar.sh
set -eu

cd "$(dirname "$0")"
SIGN="${VIGIA_SIGN:--}"
FEED="${VIGIA_FEED:-https://api.github.com/repos/a190468/Vigia/releases/latest}"
VERSION="${VIGIA_VERSION:-$(plutil -extract CFBundleShortVersionString raw AppInfo.plist)}"
WORK="$(pwd)/.build/distribuicao"
OUT="$(pwd)/build/dmg"
STAGE="$OUT/conteudo"
APP="$STAGE/Vigia.app"
DMG="$OUT/Vigia-$VERSION.dmg"

COMMIT="$(git rev-parse --short=7 HEAD)"
if [ -n "$(git status --porcelain -- Sources Package.swift AppInfo.plist AppIcon.icns empacotar.sh)" ]; then
    echo "Aviso: há alterações sem commit; este DMG não serve para publicar." >&2
    COMMIT="$COMMIT+"
fi

# O caminho desta pasta não deve ir dentro do executável.
swift build -c release --arch arm64 --arch x86_64 --scratch-path "$WORK" -debug-info-format none -Xswiftc -file-prefix-map -Xswiftc "$(pwd)=."
PRODUCTS="$WORK/out/Products/Release"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$PRODUCTS/NetScanner" "$APP/Contents/MacOS/Vigia"
cp -R "$PRODUCTS/NetScanner_NetScanner.bundle" "$APP/Contents/Resources/"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp AppInfo.plist "$APP/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
[ -z "${VIGIA_ID:-}" ] || plutil -replace CFBundleIdentifier -string "$VIGIA_ID" "$APP/Contents/Info.plist"
plutil -insert NetScannerCommit -string "$COMMIT" "$APP/Contents/Info.plist"
# Identifica o app distribuído: ele se atualiza pelas Releases, e não pelo atualizar.sh.
plutil -insert VigiaUpdateFeed -string "$FEED" "$APP/Contents/Info.plist"
strip -x "$APP/Contents/MacOS/Vigia"
# Pasta do Xcode deste Mac, que não existe em outros.
for arch in arm64 x86_64; do
    otool -arch "$arch" -l "$APP/Contents/MacOS/Vigia" | awk '/ path .*Xcode/ { print $2 }'
done | sort -u | while read -r path; do install_name_tool -delete_rpath "$path" "$APP/Contents/MacOS/Vigia" 2>/dev/null; done
xattr -cr "$APP"

# O runtime protegido e o carimbo de data são exigidos na notarização.
case "$SIGN" in
    *"Developer ID"*) codesign --force --options runtime --timestamp --sign "$SIGN" "$APP" ;;
    *) codesign --force --sign "$SIGN" "$APP" ;;
esac
codesign --verify --strict --all-architectures "$APP"

ln -s /Applications "$STAGE/Applications"
cp docs/LEIA-ME.txt "$STAGE/LEIA-ME - READ ME.txt"
hdiutil create -quiet -volname "Vigia $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO "$DMG"

if [ -n "${VIGIA_NOTARY:-}" ]; then
    codesign --timestamp --sign "$SIGN" "$DMG"
    xcrun notarytool submit "$DMG" --keychain-profile "$VIGIA_NOTARY" --wait
    xcrun stapler staple "$DMG"
fi
rm -rf "$STAGE"
(cd "$OUT" && shasum -a 256 "Vigia-$VERSION.dmg" | tee "Vigia-$VERSION.dmg.sha256")
