# Instalar o Vigia

[English](install.md)

O Vigia fica na barra de menus do Mac e avisa quando um serviço da sua rede para de responder. Requer macOS 13 ou posterior, em Macs com Apple Silicon ou Intel.

## 1. Baixar

Na página da [versão mais nova](https://github.com/a190468/Vigia/releases/latest), baixe o arquivo `Vigia-….dmg`. Use só essa página.

## 2. Copiar para Aplicativos

1. Abra o DMG.
2. Arraste o **Vigia** para a pasta **Applications** (Aplicativos), na mesma janela.
3. Ejete o disco do Vigia no Finder.

O app precisa estar em Aplicativos para se atualizar sozinho.

## 3. Liberar a primeira abertura

O Vigia não é verificado pela Apple, porque isso exige uma conta paga de desenvolvedor. Por isso o macOS bloqueia a primeira abertura. O código do app é público, neste repositório. Se preferir não liberar, não instale.

**macOS 15 ou posterior**

1. Abra o Vigia na pasta Aplicativos. Aparece o aviso “O Item Vigia Não Foi Aberto”, dizendo que a Apple não pôde verificar se ele está livre de malware. Clique em **OK**, e não em Mover para o Lixo.
2. Abra **Ajustes do Sistema › Privacidade e Segurança** e role até a parte de Segurança.
3. Ao lado de “O app Vigia foi bloqueado para proteger o Mac”, clique em **Abrir Mesmo Assim**. O botão fica disponível por cerca de uma hora depois da tentativa de abrir.
4. Confirme e informe a senha do Mac ou use o Touch ID.

**macOS 13 e 14**

Na pasta Aplicativos, clique no Vigia com a tecla Control pressionada, escolha **Abrir** e confirme.

A liberação é feita uma vez e vale só para o Vigia. Não é preciso desligar nenhuma proteção do Mac. Em um Mac administrado por empresa ou escola, essa opção pode não aparecer.

## 4. Encontrar o app

O Vigia não abre uma janela nem aparece no Dock. Procure o ícone de escotilha na barra de menus, no alto da tela, e clique nele. Se a barra estiver cheia, o ícone pode ficar escondido: feche outro app da barra para ele aparecer.

## 5. Cadastrar o primeiro serviço

Clique no ícone e em **Ajustes…**. Preencha o nome e o endereço, clique em **Salvar** e ligue **Monitorar**.

<img src="imagens/ajustes-pt-BR.png" width="600" alt="Janela de ajustes do Vigia com o cadastro de uma impressora">

- **IP / Ping:** verifica se um aparelho responde.
- **Porta TCP:** verifica se um serviço aceita conexões, como um site na porta 443.
- **Serviço Bonjour:** procura um tipo de serviço anunciado na rede, como `_ipp._tcp` para impressoras.

## 6. Permitir o acesso à rede local

No macOS 15 ou posterior, a primeira verificação mostra a pergunta “Permitir que “Vigia” busque dispositivos em redes locais?”. Clique em **Permitir**. Sem isso, o Vigia não consegue verificar nada na sua rede.

Se o menu mostrar **Sem permissão**, ligue o Vigia em **Ajustes do Sistema › Privacidade e Segurança › Rede Local**. A verificação recomeça sozinha.

Com tudo certo, o menu fica assim:

<img src="imagens/menu-pt-BR.png" width="340" alt="Menu do Vigia com dois serviços em verde e um em falha">

## Atualizar

Ao abrir, o Vigia consulta o GitHub. Se houver versão nova, o menu mostra o botão **Atualizar**. O app baixa o arquivo, confere e reabre já atualizado. Seus serviços são mantidos.

<img src="imagens/atualizar-pt-BR.png" width="340" alt="Menu do Vigia com o aviso de nova versão e o botão Atualizar">

- O macOS pode pedir de novo a permissão de rede local depois de atualizar.
- Se a atualização falhar, clique em **Baixar** e repita os passos 1 a 3, substituindo o app.

Essa consulta ao GitHub é a única conexão que o Vigia faz além das verificações que você cadastra.

## Conferir o arquivo baixado (opcional)

Cada versão traz um código SHA-256. No Terminal, compare o resultado com o que está na página da versão:

```sh
shasum -a 256 ~/Downloads/Vigia-*.dmg
```

## Desinstalar

Clique no ícone, em **Sair**, e mova o Vigia de Aplicativos para o Lixo.

## Ajuda

Use **Problema ou sugestão…** no menu do app ou escreva para app.a190468@gmail.com.
