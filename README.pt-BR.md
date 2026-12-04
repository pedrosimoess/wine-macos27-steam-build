# wine-macos27-steam-build

[English](README.md)

Compila o Wine do **código aberto do CrossOver**, publicado pela CodeWeavers, num Mac com Apple Silicon, para usar com o [steam-on-m1-wine](https://github.com/notpop/steam-on-m1-wine) e rodar a Steam de Windows.

Isso resolveu uma coisa que o Wine 11 comum não resolvia: **os lobbies multiplayer da Steam**. Com o Wine 11.0 do Gcenx, The Binding of Isaac: Repentance+ ficava preso em "Creating lobby" e não conseguia entrar no lobby de um amigo. Com este build, criar e entrar em lobbies funciona na hora.

> Este projeto não tem relação com a CodeWeavers nem é endossado por ela. CrossOver é marca registrada da CodeWeavers, Inc. Aqui só se usa o código que eles publicam sob a LGPL. Se puder, [compre o CrossOver](https://www.codeweavers.com/crossover): ele financia boa parte do desenvolvimento do Wine e inclui as partes de código fechado que este build não tem.

## Testado em

| | |
| --- | --- |
| Mac | MacBook Air M4 |
| macOS | 27.0.1, Command Line Tools 27 |
| Código do Wine | CrossOver 26.3.0 (Wine 11.0) |
| App base | Gcenx Wine Stable 11.0_1 |
| steam-on-m1-wine | [fork do alexwinskii](https://github.com/alexwinskii/steam-on-m1-wine/tree/macos26-fixes), branch `macos26-fixes` |
| Jogo | The Binding of Isaac: Rebirth + Repentance+, co-op online |

Outros jogos e o macOS 26 devem funcionar, mas não foram testados.

## Como usar

**1. Instale o steam-on-m1-wine e entre na Steam uma vez.** Siga o README dele; a instalação mínima basta. O teste foi feito com a branch `macos26-fixes` do fork, que corrige a instalação em macOS e Homebrew recentes; o projeto original pode já funcionar também.

```bash
git clone -b macos26-fixes https://github.com/alexwinskii/steam-on-m1-wine.git ~/steam-on-m1-wine
cd ~/steam-on-m1-wine
bash install.sh --minimal
```

Isso instala o `Wine Stable.app` do Gcenx (que o `build.sh` reaproveita) e cria o prefixo da Steam em `~/.wine-steam`.

**2. Compile o Wine CX.** O primeiro build leva uns 15 minutos num M4 (mais em Macs mais antigos) e uns 6 GB de disco:

```bash
git clone https://github.com/pedrosimoess/wine-macos27-steam-build.git
cd wine-macos27-steam-build
bash build.sh
```

O script instala as ferramentas do Homebrew que faltarem, baixa o código do CrossOver direto da CodeWeavers (conferindo o SHA-256), compila e cria `~/Games/wine-cx/Wine CX.app`.

**3. Abra a Steam com o Wine CX:**

```bash
bash steam-cx.sh
```

Na primeira vez o prefixo é atualizado para a nova versão do Wine, o que leva um minuto. Para voltar ao Wine 11 comum, abra o steam-on-m1-wine normalmente.

Para não mexer no prefixo original, faça uma cópia e aponte o lançador para ela:

```bash
cp -cR ~/.wine-steam ~/.wine-steam-cx
WINEPREFIX=~/.wine-steam-cx bash steam-cx.sh
```

Se a Steam já estiver aberta, o `steam-cx.sh` só a traz para a frente: abrir de novo mataria a Steam e o jogo que estiver rodando. Para ter um ícone no Dock, rode `bash make-steam-app.sh`. Ele cria `~/Applications/Steam CX.app`, que roda o `steam-cx.sh` desta pasta (rode de novo se mudar a pasta de lugar).

### DirectX 10/11 (opcional)

De fábrica, o Wine CX só oferece Direct3D 11 no nível 9_3, e a maioria dos jogos DirectX 11 nem abre. O CrossOver resolve isso com o DXVK e o MoltenVK modificado da CodeWeavers, que vêm no mesmo pacote de código. O `build-graphics.sh` compila os dois; ele precisa do Xcode completo com a licença aceita e leva uns 15 minutos:

```bash
sudo /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -license
bash build-graphics.sh
./cx dxvk on       # com a Steam fechada
```

Depois disso os jogos recebem Direct3D 11 (nível 11_0) em 32 e 64 bits. Os programas da própria Steam continuam com o DirectX do Wine, por meio de exceções por programa, do mesmo jeito que o CrossOver configura: com o DXVK, o web helper da Steam nunca abre a janela. Para isso funcionar, o `./cx dxvk on` altera uma linha do `launch-steam.sh` do steam-on-m1-wine (o original fica salvo como `launch-steam.sh.orig`). O `steam-cx.sh` confere essa alteração antes de cada abertura e a refaz se ela tiver sumido; se não conseguir, ele para em vez de abrir a Steam com a janela preta. Para atualizar o steam-on-m1-wine, veja [abaixo](#atualizar-o-steam-on-m1-wine).

O `./cx dx9 on` passa o Direct3D 9 pelo DXVK também. O Direct3D 9 do próprio Wine já funciona, então esse é opcional.

### Vídeos dos jogos (opcional)

O Wine toca vídeos e cutscenes dos jogos pelo GStreamer, que o `build.sh` deixa de fora. Sem ele, jogos que tocam vídeo pelas APIs de mídia do Windows mostram tela preta ou pulam o vídeo. O `build-gstreamer.sh` adiciona o GStreamer do mesmo jeito que o Wine Stable do Gcenx: instala o GStreamer oficial em `/Library/Frameworks` (pede sua senha uma vez), baixa o pacote de desenvolvimento oficial só pelos headers e compila o `winegstreamer` do Wine com eles. Rode com a Steam fechada. Leva de 15 a 30 minutos, quase tudo no download de ~800 MB, que é apagado no final:

```bash
bash build-gstreamer.sh
```

### O painel `cx`

| Comando | O que faz |
| --- | --- |
| `./cx` | Mostra o que está ligado |
| `./cx steam` | Abre a Steam, ou a traz para a frente se já estiver aberta |
| `./cx stop` | Fecha a Steam e tudo do Wine, e confere o wrapper do `steamwebhelper` |
| `./cx dxvk on\|off` | DirectX 10/11 pelo DXVK |
| `./cx dx9 on\|off` | DirectX 9 pelo DXVK |
| `./cx avx on\|off` | Anuncia AVX/AVX2 aos jogos. O Rosetta executa essas instruções, mas só as anuncia com `ROSETTA_ADVERTISE_AVX=1`; o CrossOver liga isso por jogo |
| `./cx retina on\|off` | Modo alta resolução (interface nítida na tela Retina). Experimental |
| `./cx cmdctrl on\|off` | O Cmd funciona como Ctrl nos programas do Windows. Também muda outros atalhos com Cmd, veja abaixo |
| `./cx update-steam` | Atualiza o steam-on-m1-wine (veja abaixo) |

Cada `off` desfaz o seu `on`, e toda mudança que mexe no prefixo pede que a Steam esteja fechada.

**Sobre o `cmdctrl`.** O Wine manda o Cmd para os programas do Windows como Alt. O Wine do CrossOver já transforma Cmd+C, Cmd+X, Cmd+V, Cmd+A e Cmd+Z nas versões com Ctrl, pelo menu Edit; o `cmdctrl on` faz o mesmo com todos os atalhos com Cmd (Cmd+F, Cmd+W...), em todos os programas do prefixo. Isso também muda atalhos com que você pode contar: o Cmd+Q chega ao programa como Ctrl+Q em vez de Alt+Q, e com os dois Cmd virando Ctrl nenhuma tecla manda mais Alt (Alt+Enter para tela cheia, Alt+F4). Os atalhos do menu do próprio Wine no Mac (Cmd+M, Cmd+H, Option-Cmd-Q para sair) continuam funcionando. Ligue pelo `cx`, não pela variável `MAC_CMD_AS_CTRL` do steam-on-m1-wine: o `steam-cx.sh` ignora essa variável.

### Atualizar o steam-on-m1-wine

Com o dxvk ou o dx9 ligado, o `launch-steam.sh` fica alterado, e um `git pull` comum no steam-on-m1-wine falha ou dá conflito. Atualize pelo `cx`, com a Steam fechada:

```bash
./cx update-steam
```

Ele tira a linha do `cx` do `launch-steam.sh`, roda `git pull --ff-only` em `$STEAM_ON_M1_WINE` e altera o arquivo de novo se o dxvk ou o dx9 estiver ligado. Se o `launch-steam.sh` tiver outras mudanças locais, ele as mostra e para sem atualizar nada, para que nunca se percam: faça commit ou stash delas no clone do steam-on-m1-wine e rode de novo. Se você já atualizou de outro jeito, o `steam-cx.sh` refaz a alteração na próxima vez que abrir a Steam.

### Configuração

Os scripts leem variáveis de ambiente. `bash build.sh --help` lista todas.

Se o seu clone do steam-on-m1-wine ou o prefixo não estiverem no lugar padrão, escreva os caminhos uma vez em `~/Games/wine-cx/config` (ou seja, `$WINE_CX_DIR/config`) em vez de definir variáveis toda vez. O `cx`, o `steam-cx.sh`, o `check-wrapper.sh` e o `make-steam-app.sh` leem esse arquivo:

```bash
# ~/Games/wine-cx/config
STEAM_ON_M1_WINE=~/Games/steam-on-m1-wine
WINEPREFIX=~/Games/meu-prefixo-steam
```

Ele aceita `STEAM_ON_M1_WINE`, `WINEPREFIX`, `WINE_APP` e `WINEMSYNC`, um `CHAVE=valor` por linha. O arquivo só é lido, nunca executado, e uma variável de ambiente vale mais que ele. O `build.sh` e o `build-gstreamer.sh` não o leem.

| Variável | Padrão | Usada por |
| --- | --- | --- |
| `WINE_CX_DIR` | `~/Games/wine-cx` | os dois |
| `OUT_APP` | `$WINE_CX_DIR/Wine CX.app` | `build.sh` |
| `GCENX_APP` | `/Applications/Wine Stable.app` | `build.sh` |
| `JOBS` | número de núcleos | `build.sh` |
| `STEAM_ON_M1_WINE` | `~/steam-on-m1-wine` | `steam-cx.sh`, `cx`, `check-wrapper.sh` |
| `WINE_APP` | `$WINE_CX_DIR/Wine CX.app` | `steam-cx.sh`, `cx` |
| `WINEPREFIX` | `~/.wine-steam` | `steam-cx.sh`, `cx`, `check-wrapper.sh`, `make-steam-app.sh`, `build-gstreamer.sh` |
| `WINEMSYNC` | `1` | `steam-cx.sh` |

### Problemas comuns

- **Janela da Steam preta depois de uma atualização.** A Steam sobrescreveu o wrapper do `steamwebhelper` do steam-on-m1-wine. Feche a Steam e rode o `steam-cx.sh` de novo: ele reinstala o wrapper toda vez que abre. A Steam também pode se atualizar com ela aberta, então a cada abertura o `check-wrapper.sh` espera o Wine fechar e confere o wrapper de novo (resultado em `~/Games/wine-cx/wrapper-check.log`; `bash check-wrapper.sh` confere na hora).
- **O `steam-cx.sh` diz que a Steam não foi aberta.** O dxvk ou o dx9 está ligado e o `launch-steam.sh` não pôde ser alterado. Se o `cx` falar em conflitos de merge, rode `./cx update-steam`. Se ele disser que a linha do `WINEDLLOVERRIDES` mudou, o steam-on-m1-wine reescreveu essa linha: desligue o dxvk e o dx9 até este repositório ser atualizado, e abra uma issue.
- **A Steam pede login de novo.** O prefixo foi aberto com o usuário do Windows `crossover` (o padrão do CrossOver). O `steam-cx.sh` define `CX_REPORT_REAL_USERNAME=1` para evitar isso. Se abrir o Wine CX de outro jeito, defina também.
- **Fechar tudo do Wine:** `pkill -9 -i -f '\.exe|wineserver|wine64-preloader'`

## Recompilar e desinstalar

Mantendo `src/` e `build/` em `~/Games/wine-cx`, o `build.sh` só recompila o que mudou. A pasta de build depende do código, então mova ou apague as duas juntas.

Para desinstalar, apague `~/Games/wine-cx`. O `build.sh` nunca modifica os prefixos nem o `Wine Stable.app`. Se você rodou o `build-gstreamer.sh`, remova também o GStreamer com `sudo rm -rf /Library/Frameworks/GStreamer.framework` (a não ser que outro app use, como o Wine Stable).

## O que foi preciso para compilar o Wine do CrossOver no macOS 27

O build usa as mesmas opções do wine-stable do Gcenx, mais correções para problemas que aparecem no macOS 27:

| Problema | Correção no `build.sh` |
| --- | --- |
| As Command Line Tools só existem em arm64, então o `xcrun` e os atalhos de `/usr/bin` quebram no Rosetta | Só o `configure` roda em x86_64. `clang` e `make` são chamados nativos da pasta das CLT, com `-arch x86_64` |
| O bison 2.3 das CLT passa na frente do Homebrew | bison e flex do Homebrew vêm primeiro no `PATH` |
| As dylibs do Gcenx têm install name sem versão, e o configure detecta SONAMEs errados | SONAMEs passados explicitamente com `ac_cv_lib_soname_*` |
| O `sfnt2fon` aborta porque o dyld não acha `libfreetype.dylib` | Links das dylibs do Gcenx na pasta de build |
| O `CW HACK 25909` do CrossOver, em `win32u/vulkan.c`, exige `SONAME_LIBVULKAN` | Build `--with-vulkan` usando o MoltenVK que vem no Wine Stable |
| O DXVK 1.10.3 não compila mais com o mingw-w64 do GCC 16 (falta `<cstdint>`, e dois remendos antigos conflitam com os headers) | O `build-graphics.sh` força `-include cstdint` e desativa os dois remendos |
| O DXVK recusa todos os níveis com o MoltenVK comum (sem geometry shaders) | O `build-graphics.sh` compila o MoltenVK da CodeWeavers, que oferece esse recurso |
| Os projetos do MoltenVK pedem macOS 10.15, que o Xcode 27 não aceita | Versão mínima elevada para 12.0 |
| O steam-on-m1-wine roda a Steam numa área de trabalho virtual sem borda, e o macOS não deixa minimizar janelas sem borda pelo menu Janela | O `patches/winemac-minimize.patch` libera o Minimizar (também com Cmd-M) e dá ao Ocultar o atalho Cmd-H; o `build.sh` aplica ele |
| Os pacotes oficiais do GStreamer não trazem pkg-config pronto para um build x86_64, e têm um `glibconfig.h` por arquitetura | O `build-gstreamer.sh` passa as opções do GStreamer direto e usa o `glibconfig.h` x86_64 |
| O `wineboot -u` também abre a Steam, porque ela está na chave Run do prefixo | O `build-gstreamer.sh` registra o `winegstreamer` com `regsvr32` |

Ainda não se sabe qual patch da CodeWeavers conserta os lobbies. Os candidatos mais prováveis estão no código de rede (`nsiproxy`, `ws2_32`). Se você descobrir, abra uma issue.

## Licença e créditos

Os scripts deste repositório estão sob a licença MIT (veja [LICENSE](LICENSE)). O Wine compilado é LGPL-2.1 ou posterior, como o código da CodeWeavers de onde vem. As bibliotecas copiadas do Wine Stable.app mantêm as licenças delas.

- [Wine](https://www.winehq.org) e [CodeWeavers](https://www.codeweavers.com), pela publicação do código
- [Gcenx](https://github.com/Gcenx/macOS_Wine_builds), pelos builds de Wine para macOS em que este se baseia
- [notpop/steam-on-m1-wine](https://github.com/notpop/steam-on-m1-wine) e o [fork do alexwinskii](https://github.com/alexwinskii/steam-on-m1-wine), por fazerem a Steam rodar no Wine 11
