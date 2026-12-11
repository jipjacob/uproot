<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <b>Português (Brasil)</b> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Um desinstalador de aplicativos para o Mac que leva os remanescentes junto.<br>
  Nativo no Apple silicon, escrito em Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Baixar o Uproot</b></a> · macOS 26 ou posterior
</p>

Arrastar um aplicativo para o Lixo deixa no seu disco os ajustes, os caches e os itens em segundo plano dele. O Uproot remove o aplicativo junto com tudo o que ele deixou para trás.

- Mostra o que encontrou antes de remover qualquer coisa, e você escolhe o que sai
- Move as coisas para o Lixo, nunca as apaga, e ajuda você a colocá-las de volta
- Encontra remanescentes de aplicativos que você removeu há muito tempo
- Busca minuciosa opcional do que os aplicativos colocam fora da Biblioteca: ferramentas de linha de comando, plug-ins, pastas com ponto
- Avisa o que não consegue remover, como uma configuração de VPN, e onde fazer isso
- Remove aplicativos que exigem senha de administrador, por meio do Finder
- Gratuito e de código aberto, sem contas, sem rastreamento, sem acesso à rede
- Em 14 idiomas: inglês, chinês (simplificado e tradicional), japonês, coreano, alemão, francês, espanhol, português (Brasil), italiano, holandês, polonês, russo e turco

O Uproot é um aplicativo SwiftUI nativo. Ele roda em Apple silicon e em Macs Intel com macOS 26.

## Instalação

1. Baixe `Uproot-x.y.z.zip` da [versão mais recente](https://github.com/jipjacob/uproot/releases/latest).
2. Descompacte e arraste o **Uproot** para a pasta **Aplicativos**.
3. Abra o Uproot. O macOS diz que não consegue verificar se o aplicativo está livre de software malicioso. Clique em **OK**.
4. Abra **Ajustes do Sistema → Privacidade e Segurança**, role para baixo e clique em **Abrir Mesmo Assim** ao lado da mensagem do Uproot. Confirme com sua senha ou com o Touch ID.
5. Abra o Uproot novamente. Ele pede o **Acesso Total ao Disco** e mostra os passos. Você pode escolher **Agora Não**; o Uproot continua funcionando, mas alguns remanescentes ficam para trás.

Os passos 3 e 4 só são necessários uma vez. O macOS pergunta porque o Uproot é gratuito e não é assinado com um certificado de desenvolvedor Apple pago. A Apple explica isso em [Abrir um app de um desenvolvedor não identificado no Mac](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Todo o código está aqui, se você quiser verificar o que ele faz.

### Por que o Acesso Total ao Disco

O macOS protege partes da sua Biblioteca, como os dados que outros aplicativos mantêm em seus contêineres do sandbox. Sem o Acesso Total ao Disco, o macOS não deixa nenhum aplicativo movê-los, então eles ficariam para trás. O Uproot lê essas pastas apenas para encontrar arquivos que pertencem ao aplicativo que você escolheu.

### Atualização

Baixe a nova versão e arraste-a para Aplicativos, substituindo a antiga. Seu histórico é mantido. O macOS pode pedir o Acesso Total ao Disco novamente; permita.

## Uso

**Apps** lista os aplicativos do seu Mac. Selecione um, ou arraste um aplicativo do Finder para a janela. O Uproot mostra o aplicativo e todos os arquivos relacionados que encontrou, agrupados por tipo, com os tamanhos. Desmarque o que você quer manter, ou use **Selecionar Tudo**, e clique em **Mover para o Lixo**.

**Busca Minuciosa** é um botão na barra de ferramentas, desativado por padrão. Quando ativada, o Uproot também procura:

- pastas ocultas na sua pasta pessoal que levam o nome do aplicativo, como `~/.docker`, e pastas em `~/.config` e `/Users/Shared`
- plug-ins que o aplicativo instalou, como plug-ins de áudio e painéis de preferências
- ferramentas de linha de comando em `/usr/local/bin` que são links para o aplicativo
- arquivos avulsos que o pacote instalador do aplicativo colocou em `/Library` ou `/usr/local`, lidos da própria lista do instalador

Tudo o que uma busca minuciosa adiciona é marcado como **Busca Minuciosa** e não é selecionado para você. Esses locais podem conter ajustes que você quer manter, ou arquivos que outros softwares também usam, então a escolha é sua.

**Remanescentes** procura arquivos de aplicativos que não estão mais no seu Mac. Aqui nada é selecionado para você. Cada entrada mostra quando seus arquivos foram alterados pela última vez: uma data recente significa que algo ainda os usa. Entradas de um desenvolvedor que ainda tem outro aplicativo instalado são listadas separadamente, porque esse aplicativo ainda pode usá-las.

**Histórico** aparece depois que você remove algo. Ele lista o que foi para o Lixo e coloca de volta com um clique, até você esvaziar o Lixo. Os itens que precisaram de uma senha de administrador foram movidos pelo Finder; coloque-os de volta pelo próprio Lixo com **Colocar de Volta** do Finder. O Histórico marca quais são.

Na primeira vez que um aplicativo precisa de uma senha de administrador, o macOS pergunta se o Uproot pode controlar o Finder. O Uproot usa o Finder para mover esses itens, e o Finder pede sua senha.

## Como o Uproot decide o que remover

Um desinstalador que adivinha pode remover os arquivos errados. O Uproot segue regras fixas:

- Ele só procura nas pastas onde os aplicativos guardam seus dados, como `~/Library/Caches`, `Preferences`, `Containers` e `Application Support`, e só nos itens diretamente dentro delas. Seus documentos nunca estão no escopo.
- Um arquivo pertence a um aplicativo quando leva o identificador de pacote do aplicativo ou o nome exato que você vê no aplicativo. O Uproot não procura correspondência em partes de nomes.
- Os aplicativos da própria Apple e tudo que se chama `com.apple.*` nunca são removidos.
- Quando outro aplicativo instalado pode ser dono de um arquivo, ele fica, ou é mostrado desmarcado com o motivo.
- Auxiliares que um aplicativo embute mas não escreveu, como um Python incorporado ou um atualizador, não contam: seus arquivos pertencem a esse software, onde quer que ele esteja instalado.
- O aplicativo vai primeiro. Se o macOS se recusar a movê-lo, os dados dele ficam onde estão.
- Não há nenhum código que apague permanentemente. Tudo vai para o Lixo.

## O que o Uproot deixa em paz

O Uproot avisa quando vê uma destas coisas no aplicativo que você está removendo, e abre o lugar certo para você:

- Configurações de VPN e de filtro de rede que um aplicativo adicionou. O macOS guarda todas juntas em um único arquivo protegido, então remova-as em Ajustes do Sistema, em VPN.
- Auxiliares que um aplicativo inicia no início de sessão. O macOS os lista em Geral › Itens de Início de Sessão e Extensões.
- Itens em segundo plano que já estão em execução. Seus arquivos vão para o Lixo, mas eles continuam rodando até você encerrar a sessão ou reiniciar.

E estas coisas ele nunca toca nem lê:

- Seu chaveiro. Um aplicativo pode ter guardado senhas ou tokens ali; procure o nome dele no Acesso às Chaves.
- Pastas entre seus próprios arquivos, como uma pasta que um aplicativo criou em Documentos.
- Pastas que um instalador criou; uma busca minuciosa oferece os arquivos avulsos do instalador, não as pastas dele.

## Compilar a partir do código-fonte

Você precisa do Xcode 26 ou posterior.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Escolha o esquema **Uproot** e execute. O arquivo de projeto é gerado a partir de `project.yml` com o [XcodeGen](https://github.com/yonaskolb/XcodeGen); execute `xcodegen generate` depois de alterá-lo.

As regras para encontrar e remover arquivos ficam no pacote `UprootCore` e têm seus próprios testes:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

As traduções ficam em `Localization/`, um arquivo por idioma; `python3 scripts/make-strings.py` as verifica e escreve os catálogos de strings. `scripts/e2e.sh Uproot <folder>` executa o aplicativo compilado em um Mac de mentira: analisa, remove e restaura um aplicativo fictício. `scripts/release.sh <version>` gera o zip de uma versão.

O esquema **Uproot Lite** é uma variante com sandbox, mantida para uma possível edição para a Mac App Store. O sandbox o impede de mover aplicativos instalados por um pacote instalador e os contêineres de outros aplicativos, por isso ele não é lançado.

## Licença

[MIT](../../LICENSE)
