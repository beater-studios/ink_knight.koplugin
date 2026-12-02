<p align="center">
  <img src="docs/brand/banner_pt.png" alt="Ink Knight: xadrez em e-ink, offline e no Lichess">
</p>

<p align="center">
  <strong>Xadrez em e-ink, offline e no Lichess. Motor, táticas, lições e relógio sem internet, e partidas ao vivo e por correspondência com a sua conta do Lichess, tudo dentro do KOReader.</strong>
</p>

<p align="center">
  <a href="#o-que-ele-faz">O que ele faz</a> ·
  <a href="#instalação">Instalação</a> ·
  <a href="#conecte-sua-conta">Conecte sua conta</a> ·
  <a href="#o-que-fica-de-fora">O que fica de fora</a> ·
  <a href="#desenvolvimento">Desenvolvimento</a> ·
  <a href="README.md">Read in English</a>
</p>

> [!NOTE]
> O Ink Knight não é um produto oficial do Lichess e não tem vínculo com ele.

## O que ele faz

<table>
  <tr>
    <td width="25%" align="center"><img src="docs/screenshots/pt/start.png" alt="Primeira tela, com jogar online e jogar offline"><br><sub><b>Primeira tela</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/games.png" alt="Suas partidas, com os desafios recebidos e enviados acima delas"><br><sub><b>Suas partidas</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/game.png" alt="Uma partida em andamento no tabuleiro Jornal, com peças Merida, coordenadas e relógios"><br><sub><b>Jogando</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/puzzle.png" alt="Uma tática aguardando o melhor lance"><br><sub><b>Táticas</b></sub></td>
  </tr>
  <tr>
    <td width="25%" align="center"><img src="docs/screenshots/pt/styles.png" alt="Escolha do estilo do tabuleiro, com uma amostra de cada um"><br><sub><b>Estilos</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/moves.png" alt="Os lances de uma partida, dois por linha, com o mostrado em destaque"><br><sub><b>Lista de lances</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/hint.png" alt="Uma partida contra o motor offline, com um lance sugerido marcado"><br><sub><b>Dica offline</b></sub></td>
    <td width="25%" align="center"><img src="docs/screenshots/pt/two_players.png" alt="Uma partida entre duas pessoas no mesmo aparelho"><br><sub><b>Duas pessoas</b></sub></td>
  </tr>
</table>

- **Você escolhe ao abrir:** a primeira tela pergunta se você quer jogar online ou offline, e o Lichess só é contatado se você escolher online. A hora e a bateria ficam na parte de baixo de todas as telas.
- **Jogar:** procure adversário em rapid e clássico, por correspondência, desafie um amigo (também em blitz ou sem limite de tempo) ou jogue contra o computador do Lichess, no xadrez normal ou no Chess960. No desafio, você pode escolher a cor. Os desafios que você enviou ficam ao lado dos recebidos, e dá para cancelá-los.
- **Várias partidas ao mesmo tempo:** a lista mostra de quem é a vez, com as que aguardam você no topo. Ela atualiza no intervalo que você escolher.
- **Durante a partida:** relógios, o material que cada lado tem a mais com um "+n" para quem está na frente, promoção, pedidos de empate e empate por repetição, pedir para voltar lance, dar tempo, desistir e cancelar. A lista de lances fica a um toque, aqui e nos outros modos, e começa com o nome da abertura, mesmo sem internet (numa partida do Lichess, depois que ela termina). No fim, é só jogar de novo. Uma conexão perdida volta sozinha.
- **Táticas:** um lote fica guardado no aparelho para resolver sem internet, e os resultados vão para o Lichess quando o Wi-Fi voltar. Também tem táticas por tema e por abertura, o histórico das que você tentou, seus resultados e a tática do dia, e dá para escolher a dificuldade, comparada ao seu rating de táticas, e a cor com que você joga. Dá também para revisar as táticas que você errou nos últimos 30 dias, inclusive as erradas no site.
- **Rever:** suas partidas anteriores e favoritas, lance a lance, com o que o Lichess sabe de cada posição: a avaliação, os lances mais jogados (no Lichess, por mestres e nas suas próprias partidas) e, perto do fim, o resultado com jogo perfeito, e, numa partida analisada no site, a precisão de cada jogador, com um gráfico da avaliação e um toque até o seu primeiro erro. Quando uma partida termina, um cartão oferece a revisão; se o Lichess não a analisou, o Stockfish do plugin analisa, e avisa que a análise é dele.
- **Transmissões:** acompanhe os torneios de tabuleiro que o Lichess retransmite, ao vivo ou encerrados, com a classificação, as partidas de cada rodada e o relógio dos dois jogadores, e guarde um torneio no aparelho para ver sem internet.
- **Estudos:** os seus estudos e os de qualquer jogador, uma busca e os populares, guardados no aparelho para ler sem internet, com os comentários e as setas de cada capítulo, e os capítulos interativos jogados lance a lance.
- **Jogadores:** busca por nome, quem você segue e está online, perfis com a atividade recente, suas notas privadas, o rating FIDE e os recordes de Puzzle Storm, gráfico de rating com estatísticas, o seu histórico contra alguém e o top 10 de cada rating.
- **Offline:** jogue contra o Stockfish, que vem com o plugin e roda no leitor sem travar a tela, em 8 níveis, do iniciante à força total, no xadrez normal ou no Chess960, com escolha de cor, desfazer lance e dicas, e continue a partida depois. Outros motores UCI feitos para o seu aparelho, como um Stockfish mais novo ou o Leela Chess Zero com uma rede Maia, podem ser postos na pasta de motores (`koreader/ink_knight/engines`) e aparecem como adversários; um que pesquisa lances também pode dar as dicas e analisar suas partidas. O Stockfish vem feito para ARM de 32 bits, o processador dos Kindles, Kobos e da maioria dos leitores. Ou jogue contra outra pessoa no mesmo aparelho, com relógio se quiser, ou resolva as 5000 táticas que vêm com o plugin, sem precisar de conta, na dificuldade que você escolher. Depois de uma partida, o Stockfish, que vem com o plugin e roda no leitor, julga cada lance como o Lichess faz, com um resumo de precisão, imprecisões, erros e erros graves. Ele também analisa as suas partidas do Lichess que o site não analisou, e avisa que a análise é do plugin. Monte qualquer posição no editor e jogue a partir dela. Para iniciantes, Aprenda xadrez traz as 18 etapas do app do Lichess, de como cada peça anda até o xeque-mate, com estrelas para pegar, e Praticar traz as lições de prática do Lichess: xeque-mates, táticas e finais jogados contra o motor, ou guiados lance a lance. Tem também treino de coordenadas: ache a casa pedida, ou diga o nome da casa marcada, contra o relógio. E um relógio de xadrez para jogar num tabuleiro de verdade, com o aparelho entre os jogadores. Suas partidas por correspondência também ficam no aparelho: dá para vê-las e fazer o seu lance com o Wi-Fi desligado, e ele vai para o Lichess na próxima vez que você jogar online, se a partida ainda estiver como você deixou.
- **Seu tabuleiro:** cinco estilos de tabuleiro, incluindo as casas hachuradas dos diagramas impressos, e três coloridos para telas e-ink coloridas, sete conjuntos de peças e coordenadas nas bordas.
- **Tela de descanso:** se o aparelho dorme com o Ink Knight aberto, aparece a partida que está na tela, ou a que espera o seu lance, no lugar da capa do livro, e a capa do Ink Knight quando não há nenhuma. Vale quando a tela de descanso do KOReader mostra a capa do livro.

## Instalação

1. Baixe `ink_knight.koplugin.zip` da [última release](https://github.com/beater-studios/ink_knight.koplugin/releases/latest).
2. Extraia em `koreader/plugins/`, de forma que exista `koreader/plugins/ink_knight.koplugin/main.lua`.
3. Reinicie o KOReader. O plugin fica no menu Ferramentas, como **Ink Knight**.

A release tem mais dois pacotes, com o mesmo plugin e mais táticas para resolver sem internet: `ink_knight-20000-puzzles.koplugin.zip` (cerca de 1,2 MB) e `ink_knight-50000-puzzles.koplugin.zip` (cerca de 2,5 MB), contra 5000 táticas no pacote de sempre. Para trocar, extraia outro por cima da pasta instalada; o seu progresso é mantido.

O idioma segue o do KOReader: português, inglês ou espanhol. Em qualquer outro idioma, usa inglês.

As suas opções, as partidas sem internet e os problemas salvos ficam em `koreader/settings/ink_knight.lua`, e o token em `koreader/settings/ink_knight_token` ou, num Kindle, em `/var/local/ink_knight`. Para desinstalar, apague a pasta do plugin e esses arquivos, e revogue o token no Lichess.

## Conecte sua conta

O Ink Knight usa um token pessoal, que só você pode criar e revogar.

1. No Ink Knight, toque em **Conectar conta** e **Criar token no Lichess**. Um QR code abre [a página de criar token](https://lichess.org/account/oauth/token/create) no celular com as permissões marcadas. Sem câmera, ligue na página só estas:
   - Jogo externo: `board:play`, a única necessária para jogar online
   - Interações: `follow:read` e `follow:write`, para quem você segue e quem você bloqueia
   - Problemas: `puzzle:read`, para os lotes, os temas, as aberturas e o seu histórico, e `puzzle:write`, para enviar os resultados
   - Jogar partidas: `challenge:write`, só para dar tempo ao adversário
   - Opcional, só para adicionar ou remover favoritos: `preference:write`. Ela vem desmarcada, porque também permite mudar as preferências da conta, o que o Ink Knight nunca faz.
   - Opcional, só para as suas notas privadas sobre jogadores: `note:write`, que o Lichess pede até para lê-las. Ela vem desmarcada.
   - Opcional, só para trazer as suas preferências do site (promover sempre para dama, coordenadas, confirmação de lances e conjunto de peças): `preference:read`. Ela só lê, então já vem marcada.
   - Opcional, só para ler os seus estudos privados: `study:read`. Ela só lê, então já vem marcada. Estudos públicos não pedem permissão nenhuma.
2. Crie o token, copie e toque em **Já criei: colar o token**.
3. Na mesma rede Wi-Fi, aponte o celular para o QR code ou digite em qualquer navegador o endereço que aparece embaixo dele, toque em **Permitir** no leitor e cole o token.

Sem uma permissão, o resto continua funcionando, e o que depende dela avisa o que falta quando você toca, inclusive as opcionais. Em **Configurações > Permissões do token** você vê o que o seu token permite. O Lichess não altera um token existente, então para adicionar uma permissão é preciso criar outro.

> [!WARNING]
> Em um Kindle, o token fica na partição do sistema, fora do alcance pelo USB, onde o Ink Knight o mantém privado. Os serviços do próprio Kindle conseguem acessá-lo depois de reiniciar, até você abrir o Ink Knight. Em outros aparelhos, o Ink Knight confere se o arquivo pode mesmo ser protegido, e avisa quando não pode, porque o armazenamento compartilhado ignora permissões de arquivo. O que roda como root ainda consegue lê-lo, inclusive outros plugins, então, se perder o aparelho ou suspeitar de vazamento, revogue o token no Lichess. Nunca o publique.

<details>
<summary><b>O que protege o seu token</b></summary>

<br>

- **Enviado só ao Lichess**, por HTTPS com o certificado conferido, e mantido em memória durante o uso.
- **A página na sua rede** só existe enquanto aquela tela está aberta, exige um código aleatório no endereço e o seu toque no leitor, atende um só aparelho, só funciona em redes privadas e recusa outros sites. Como um servidor local não tem certificado, use em uma rede de confiança.
- **Só o necessário.** As permissões acima não enviam mensagens privadas, não mudam a sua conta e não leem o seu e-mail.

A lista completa está em [docs/design.md](docs/design.md), em inglês.

</details>

## O que fica de fora

- **Bullet e torneios:** o e-ink é lento demais para eles. O Lichess só permite blitz por desafio direto.
- **Ajuda de motor em partida do Lichess:** é trapaça e pode banir a conta. O motor offline nunca toca em uma partida do Lichess.
- **Bots:** essa API exige transformar a conta em conta de bot.

## Compatibilidade

- Feito para o KOReader 2026.07 e para telas sensíveis ao toque, sempre em retrato. Desenvolvido para um Kindle básico da 10ª geração (firmware 5.18.1).
- Usa só o que vem com o KOReader, sem nada mais para instalar.
- Em uma partida ao vivo, o relógio continua correndo se você sair da tela, então o Ink Knight pergunta antes. Durante uma partida com relógio, o aparelho fica acordado, o que gasta bateria. O botão de ligar continua fazendo ele dormir.

## Desenvolvimento

Com o [LuaJIT](https://luajit.org) e o `zip` instalados, a partir da raiz do repositório, isto roda os testes, confere os textos dos três idiomas e gera o pacote:

```sh
sh tools/check.sh
```

O desenho, as ferramentas e o processo de publicação estão em [docs/design.md](docs/design.md), em inglês. Contribuições são aceitas sob a licença do projeto.

## Licença

[GPL-3.0](LICENSE), somente a versão 3. Você pode usar, estudar, modificar e redistribuir, mantendo aberto sob a mesma licença.

Lichess é marca de seus titulares, e esta licença não concede direitos sobre ela nem sobre os nomes "Ink Knight" e "Beater Studios". Veja o [NOTICE](NOTICE). As peças clássicas são desenhadas com a fonte FreeSerif, que vem com o KOReader. As peças Cburnett e Merida são de Colin M.L. Burnett e Armando Hernandez Marroquin, sob a GPLv2 ou posterior; Chessnut, de Alexis Luengas, sob a Apache 2.0; MPChess, de Maxime Chupin, sob a GPLv3 ou posterior; Kiwen Suwi, de neverRare, sob a CC BY 4.0; e Formas (Shapes), de flugsio, sob a CC BY-SA 4.0. Os nomes das aberturas e as táticas incluídas vêm dos dados abertos do Lichess, em domínio público (CC0), e as lições de Aprenda xadrez e seus textos e as lições de prática, do app oficial do Lichess, sob a GPL-3.0, estas escritas para o lichess.org por seus autores e traduzidas aqui para português e espanhol.

---

<p align="center">
  <sub>Feito por <a href="https://beaterstudios.com/">Beater Studios</a></sub>
</p>
