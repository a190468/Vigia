# Vigia

Aplicativo nativo de barra de menus para macOS, escrito em Swift e SwiftUI.

[Assista à apresentação em vídeo](https://github.com/a190468/Vigia/releases/download/v0.4.0/vigia-apresentacao.mp4) (1 minuto, sem som).

## Instalar

Baixe o DMG na página da [versão mais nova](https://github.com/a190468/Vigia/releases/latest) e siga o [manual de instalação](docs/instalacao.md) ([in English](docs/install.md)). O app não é verificado pela Apple, e o manual mostra como liberar a primeira abertura.

## Compilar

Requer macOS 13 ou posterior e Swift 6.

```sh
swift run
```

Para montar um aplicativo `.app` com a declaração de uso da rede local:

```sh
./build-app.sh
open build/Vigia.app
```

Para instalar em Aplicativos, ou atualizar com o que está no `main` do GitHub:

```sh
./atualizar.sh
```

O comando não mexe nos arquivos nem no branch desta pasta: baixa e compila em `~/Library/Caches/com.a190468.NetScanner.atualizacao`. Se o app instalado estiver aberto, ele é fechado e reaberto. O commit instalado aparece na tela Sobre.

O app instalado também faz isso sozinho: ao iniciar, compara o seu commit com o `main` e, se houver um mais novo, mostra o botão Atualizar no pop-up. Ele usa o git, o acesso ao GitHub e as ferramentas de compilação da máquina. O registro da última atualização fica em `~/Library/Logs/Vigia-atualizacao.log`.

O app instalado pelo DMG não usa nada disso. Ao iniciar, ele consulta a Release mais nova, baixa o DMG, confere o SHA-256 informado pelo GitHub, a assinatura e a versão, e só então se substitui (`ReleaseUpdate.swift`).

## Publicar uma versão

1. Mude `CFBundleShortVersionString` e `CFBundleVersion` no `AppInfo.plist`, inclua a versão em `Release.swift` e faça o commit.
2. Rode `./empacotar.sh`. O DMG universal e o SHA-256 ficam em `build/dmg`.
3. Crie no GitHub uma Release com a tag `v` seguida da versão, como `v0.4.0`, e anexe os dois arquivos. O DMG tem de ser o único da Release.

Sem conta paga da Apple, o DMG sai com assinatura local e sem notarização. O começo do `empacotar.sh` explica como assinar e notarizar com um certificado Developer ID.

O identificador `com.a190468.NetScanner` guarda o primeiro nome do app. Ele não muda porque é o que preserva as configurações e a permissão de rede local de quem já usa o Vigia.

## O que já está implementado

- Ícone monocromático na barra de menus: escotilha com selo de confirmação (tudo OK), disco com exclamação (falha) ou escotilha simples (inativo ou aguardando).
- Pop-up na barra de menus com estado geral verde, vermelho ou cinza.
- Aviso de versão mais nova ao iniciar, com botão para atualizar.
- Monitoramento de IP via ping, porta TCP e serviço Bonjour.
- Janela de ajustes em duas colunas: lista de serviços à esquerda, com o estado de cada um, e Monitorar, Verificar a cada e Idioma sempre visíveis abaixo dela; o formulário à direita.
- Cadastro, edição, remoção e habilitação individual de verificações, com aviso antes de descartar alterações não salvas.
- Serviço em falha mostra quando foi verificado e pode ser verificado de novo na hora.
- A falha só aparece depois de três tentativas seguidas; enquanto durar, o serviço é verificado a cada minuto.
- Intervalo configurável, iniciado em 10 minutos.
- Preferência de idioma Português (Brasil) ou inglês.
- Persistência local das configurações.
- Janela Novidades com o histórico por versão: versões à esquerda, o que mudou em cada uma à direita (lista em `Release.swift`).
- Tela "Problema ou sugestão…" no menu, que abre um rascunho de e-mail já com as versões do app e do macOS ou copia o endereço de contato.
- Janela Sobre com versão, commit, requisito de sistema e licença.

Tipos Bonjour podem ser informados como `_ipp._tcp`, `_airplay._tcp`, `_googlecast._tcp`, `_smb._tcp`, `_afpovertcp._tcp`, `_ssh._tcp`, `_http._tcp`, `_hap._tcp` ou `_matter._tcp`.

## Estrutura

- `Sources/Vigia/`: código Swift.
- `Sources/Vigia/Resources/AppIcon.png`: ícone de escotilha usado dentro do app.
- `AppIcon.icns`: o mesmo ícone, para o Finder e os Ajustes do Sistema.
- `AppInfo.plist`: metadados do aplicativo e descrição do acesso à rede local.
- `build-app.sh`: montagem e assinatura do bundle `.app`.
- `empacotar.sh`: montagem do DMG para distribuição.
- `docs/`: manual de instalação e o texto que vai no DMG.
- `atualizar.sh`: verifica, instala ou atualiza o app em Aplicativos a partir do `main`. Vai dentro do app, que o chama por `Updater.swift`.
