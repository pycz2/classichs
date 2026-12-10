# Registro de alterações

Formato: [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versões: [SemVer](https://semver.org/lang/pt-BR/).

## [Unreleased]

## [0.81.0] - 2026-12-10

### Adicionado
- O nicho de um baralho vazio brilha: um magma laranja uniforme sob uma névoa leve, uma borda clara que tremula e uma luz suave que sai do nicho. O fogo acende devagar quando o último card é comprado e se apaga quando um card volta para o baralho.
- A velocidade das animações nas Configurações agora também pode ficar mais lenta: 0,75x, 0,5x ou 0,25x.

### Alterado
- Os baralhos ficam nos nichos da borda direita do tabuleiro, em perspectiva, como no original, e os cards têm cantos arredondados.
- Um card comprado sai do nicho de costas para você, se endireita acima dele e só então voa: o seu se vira de frente para você no caminho, o do oponente voa até ele de costas. Um card que entra num baralho faz o mesmo ao contrário, e o card de fadiga também sai do nicho vazio.
- O pavio do turno é uma corda pintada com sombra: sai de baixo de "Finalizar Turno" e queima em direção ao botão, com uma brasa acesa, uma chama pequena, faíscas, fumaça e cinzas. Quando o fogo chega ao botão, ouve-se uma explosão, o botão vira para o turno do oponente e o tabuleiro treme, junto com as manchas de dano, os números flutuantes e os cards em voo.
- O brasão da classe sob o retrato do herói fica num medalhão redondo da cor da classe.
- "Finalizar Turno", o relógio e os baralhos subiram para que o meio do botão fique na linha do pavio. As duas barras de mana estão alinhadas, e o Poder Heroico e a arma do oponente ficam um pouco mais abaixo.
- A dica do baralho mostra os cards no baralho e na mão com dois ícones pequenos com números em vez de palavras. Ela aparece mais cedo: 0,2 segundo depois que você aponta para o baralho.
- Os versos "Arcano", "Ouro" e "Noite" agora são pintados como os outros seis: uma estrela num anel sobre roxo, um sol sobre dourado, uma lua crescente com estrelas sobre azul-escuro.
- Os cristais de mana na partida agora são imagens no estilo dos ícones do jogo: gemas azuis hexagonais em engastes de bronze. Cheio, gasto, ainda não ganho, travado por sobrecarga, temporário (da Moeda) e prestes a ser gasto pelo card sob o ponteiro, cada estado tem a própria aparência. Um pequeno cadeado fica sobre os cristais que a sobrecarga vai travar no próximo turno, e o número de mana ao lado não mudou.
- Os níveis do bot foram redesenhados em bronze: um medalhão na cor do nível com uma, duas, três ou quatro espadas e o mesmo número de gemas embaixo. As mesmas imagens estão nos botões de nível da janela "Adicionar bots" de um torneio, com o rótulo "Nível" centralizado em cima. No Treino, o título "Dificuldade do bot" também fica centralizado sobre os botões de nível.
- A lista de torneios e o cabeçalho de um torneio mostram o novo ícone de torneio no lugar da taça antiga.
- O cursor do jogo foi redesenhado no mesmo estilo de bronze: uma seta escura com aro de bronze, âmbar sobre os botões e com um card enquanto você segura um, uma mira de bronze com um ponto verde e um sinal vermelho de proibido. A ponta da seta e o centro da mira apontam para o mesmo lugar de antes, e a chave "Cursor do sistema" funciona como antes.

### Corrigido
- Os emojis aparecem em todo lugar no chat de torneios e nas mensagens privadas. Na versão para navegador eles eram quadradinhos: um jogo no navegador não tem as fontes do sistema, e a fonte do jogo não tinha emojis. Agora o jogo traz a própria fonte de emojis coloridos, então eles ficam iguais no navegador e no aplicativo.
- Na versão para navegador, os emojis do seletor do sistema (Ctrl+Cmd+Espaço no Mac) agora vão para a linha da mensagem. Antes, o emoji escolhido se perdia.

## [0.80.0] - 2026-12-10

### Alterado
- Todos os ícones da interface foram redesenhados em um só estilo: bronze antigo gravado com luz vindo de cima à esquerda, muitos com um detalhe colorido (esmalte vermelho, azul ou verde, uma gema ou um selo de cera). Os botões do menu, as abas de modo, os filtros da coleção, os brasões das classes, as estrelas de ranque, os botões de replay e os ícones de torneio têm as novas imagens.

## [0.79.0] - 2026-12-10

### Adicionado
- Códigos de baralho dos sites atuais agora são importados: o jogo também reconhece cards antigos pelos números das reedições posteriores (o conjunto Núcleo de 2021 e outros). Se um card não existe na versão do jogo escolhida, a mensagem diz o nome dele.
- Exportar um baralho copia, junto com o código, a lista do baralho no idioma do jogo, como no original: nome do baralho, classe, formato, versão e uma linha por card. A importação entende esse texto.
- No Treino você escolhe o baralho do bot: o básico, um baralho pronto aleatório da classe dele ou de qualquer classe, ou um baralho pronto específico. No Padrão o bot só usa baralhos Padrão, e a escolha fica salva.
- O seu verso da carta agora fica no servidor, um por conta; sem servidor, vale o das configurações do aparelho. Na partida, o oponente e os espectadores veem os seus cards com o seu verso, e os do oponente com o dele. As configurações mostram o verso da carta como imagem, com o nome ao passar o ponteiro, e um clique abre uma janela com todos os versos desta versão.
- Um baralho pode ter o próprio verso da carta e o próprio retrato do herói, pelo botão ao lado do nome do baralho. Os retratos (Medivh, Magni e outros) são escolhidos por classe quando o jogo tem as imagens deles. Um baralho sem eles usa os seus de sempre.
- O jogo tem o próprio cursor, uma seta escura com aro dourado. Ele fica âmbar sobre um botão ou um card na mão, vira um anel dourado ao escolher um alvo e um círculo vermelho riscado sobre o que não pode ser alvo. A chave "Cursor do sistema" nas Configurações traz o cursor de sempre de volta.
- Cada golpe mostra uma mancha com o número no lacaio ou herói ferido. Todos os golpes de um mesmo passo aparecem juntos, um golpe num Escudo Divino mostra 0, e um herói com armadura mostra um só número para o golpe inteiro. A cura aparece como um brilho verde com "+N".
- A música de um lendário também toca quando ele sai do baralho (Remendo, o Pirata depois de um pirata, lacaios com Recrutar). Cópias e fichas não a tocam.
- Um pacote de mídia pode mudar conforme a versão do jogo, e cada versão soa como na sua época: a fala antiga do Remendo, o Pirata antes do enfraquecimento, Senhora da Dor e Súcubo antes da reformulação de 2019, as falas antigas e novas de Andarilho das Lendas Cho e Guardiã de Segredos. Os ranks de iniciante 50–26, os ranks 25–1 e Lenda mostram as medalhas de verdade quando o pacote de mídia as tem.

### Alterado
- Os baralhos ficam na borda direita do tabuleiro, em nichos da moldura, como no original: o do oponente acima de "Finalizar Turno", o seu abaixo. O card aparece inteiro, de costas para você, com uma faixa de espessura à direita que afina conforme você compra.
- Um lacaio com Grito de Guerra que você coloca e depois mira já fica no lugar dele desde o início, e o Grito de Guerra sai dali. Antes ele voltava em direção à mão enquanto o Grito de Guerra acontecia.
- No celular, os baralhos em "Meus Baralhos" não têm mais botões pequenos. Tocar num baralho abre embaixo botões grandes "Editar", "Copiar", "Exportar Código" e "Excluir".
- O bot não desiste mais quando vê que vai perder no próximo turno. Ele joga o turno até o fim com Provocar, cura, armadura, remoção de ameaças e os próprios ataques, e escolhe a jogada com que resiste por mais tempo. Todos os níveis jogam assim.
- Numa partida em rede, os dois jogadores veem o mesmo tabuleiro, e os espectadores e o replay da partida também.
- As partidas amistosas funcionam dentro das versões do jogo: se o seu amigo está em outra versão, o jogo oferece mudar para ela. Quem convida escolhe o modo (Padrão ou Livre), e os baralhos são escolhidos para esse modo.
- Os ícones ficam nítidos em qualquer tela: Retina, janela grande, 4K e navegador. Antes eles eram esticados e ficavam borrados.
- O jogo ajusta o nome, o texto e a raça de cada card ao tamanho que ele tem na tela: na mão, na Coleção, ampliado. A letra ficou maior em todos os idiomas, as linhas saem com tamanho parecido, e o texto não invade mais as gemas.
- A imagem de um card agora pode ser enquadrada separadamente para o histórico de partidas, as listas de baralho, a imagem redonda de um jogador e a Classificação. O seletor de janelas do Studio tem essas janelas.

### Corrigido
- Um efeito agora causa todo o dano antes que algo morra. Nas versões do jogo anteriores a junho de 2015, Patada matava um Golem Colheiteiro e depois acertava o Golem Danificado que ele deixava; agora esse golem sobrevive. Tiro Explosivo nessas versões, Ferro Negro Bisbilhoteiro e Destruição Elemental funcionam do mesmo jeito.
- Com Cristaleiro Kangor no tabuleiro, o texto dos feitiços e do Poder Heroico mostra a cura dobrada.
- As sombras de lacaios, heróis, Poder Heroico e arma ficam mais perto deles, e o ataque de um card não se separa mais da espada atrás dele quando o card se inclina. As bordas das dicas de palavras-chave não são mais cortadas. Cards lançados ao serem comprados e cards que vão do baralho para a mão sem compra diminuem o baralho no momento certo.
- Os retratos dos heróis na lista de baralhos não somem mais depois de folhear a Coleção por muito tempo.
- Torneios em qualquer versão que não seja a padrão agora veem os baralhos dessa versão, em vez de dizer "nenhum baralho". As partidas de bots nos torneios dividem as vagas por igual, e um torneio pequeno não espera mais enquanto um grande ocupa todas as vagas.
- Enviar um relato de problema com mensagem de voz não trava mais o jogo: a gravação é preparada em segundo plano, com uma barra de progresso durante a preparação e o envio. A versão web volta a gravar a mensagem de voz.

## [0.78.1] - 2026-12-03

### Adicionado
- A busca da Coleção e do editor de baralho também encontra cards por raça e por palavra-chave. Por exemplo, "murloc" mostra todos os murlocs e "provocar" todos os cards com Provocar. Os nomes valem no idioma do jogo e em inglês, maiúsculas e acentos não importam, e basta parte da palavra ("murl", "deathr").
- Na Arena, um card da lista do baralho pode ser visto grande com suas dicas: passe o ponteiro sobre ele ou, no celular, segure o dedo nele. Funciona na Arena local e em um servidor.
- Escudo Divino agora é uma suave cúpula dourada sobre o lacaio; quando um golpe tira o escudo, a cúpula brilha e se desfaz. Imune envolve um lacaio ou herói num anel prateado e azul com runas. Um lacaio ferido com Enfurecer brilha em vermelho por dentro, um lacaio com aura espalha ondas de luz pela mesa, um lacaio adormecido fica selado em âmbar escuro e um herói em Forma de Sombra fica envolto em fumaça violeta.
- Venenoso e Inspirar têm marcas próprias. Um Último Suspiro dado por um feitiço (Espírito Ancestral, Alma da Floresta) agora também mostra a caveira.
- A cópia de um card com Eco na mão fica pálida e translúcida, como um fantasma. Enquanto você segura um card com Feitiço Duplo, uma cópia translúcida fica no lugar dele na mão, e a cópia de verdade aparece exatamente ali.
- Ao passar o ponteiro sobre a Missão de um herói, os dois jogadores veem o progresso dela e, na Missão do ladino, também os cards mais jogados.
- Um torneio pode ter dois banimentos, e então cada um traz dois baralhos a mais. O dado ao lado do nome do torneio inventa um nome com três palavras inglesas aleatórias, e o horário de início agora também anda de um em um minuto.

### Alterado
- Um baralho Livre fica envolto em hera pintada, com cachos de folhas nos cantos e uma sombra suave. Assim aparecem as linhas de baralho, o topo do editor, os modelos e os baralhos no servidor e nos torneios. No servidor, enquanto Padrão está escolhido, os baralhos Livres continuam visíveis, mas cinza, e a dica diz por quê.
- Os cards ganharam um pouco mais de relevo: uma textura de papel quase invisível sob o texto, uma trama leve de tecido sobre o fundo colorido, o nome numa fita desenrolada como um pergaminho e molduras mais finas e chanfradas em volta da imagem e do card. Textos e números se leem como antes, e uma partida com cards na mão até roda um pouco mais rápido.
- Todos os ícones da interface agora têm relevo e uma sombra suave. As estrelas de rank são em relevo, e uma estrela vazia parece um encaixe entalhado. Os modos de jogo (Jogar e Arena, Casual e Ranqueada, Padrão e Livre) são escolhidos por ícones com dica, e o escolhido tem contorno dourado.
- Os cards que se transformam a cada turno na mão não tremem mais e balançam devagar sob um leve brilho furta-cor. Com "Efeitos reduzidos", todos os novos efeitos da mesa são desenhados sem animação.
- O texto dos feitiços e do Poder Heroico mostra o dano e a cura como realmente serão, contando Dano Mágico e Profeta Velen, entre asteriscos como no original.
- Um lacaio que você manda atacar, o card jogado e o Poder Heroico param de brilhar na hora, também em partidas no servidor. Um lacaio com Rapidez que neste turno só pode atacar lacaios brilha num verde um pouco mais claro.
- O baralho fica em pé, reto, na sua fenda e afina a cada card comprado. As janelas dos cards não citam mais a expansão.

### Corrigido
- Roubar Vida e Fogo Sagrado curam no mesmo instante em que causam dano. Metamorfose, Garra e Morder dão ataque e armadura juntos, e o ataque do herói não aparece mais antes do efeito.
- Um personagem congelado no próprio turno, quando já não podia atacar, continua congelado durante todo o turno seguinte.
- O botão de formato do editor de baralho mostra o formato do baralho. Os ícones do topo do menu de jogo no servidor não cobrem mais a linha abaixo, e se uma versão não tem WebRTC, o motivo aparece sob "Partida por código".

## [0.78.0] - 2026-12-03

### Adicionado
- Um novo menu do jogo, mais curto e igual em todas as versões: "Jogar" (um jogador: treino e tutorial; multijogador: em um servidor, partida por código, torneios), "Coleção", "Classificação", "Replays", "Configurações", "Sair do jogo". Menus, modos, servidores, amigos e filtros usam o mesmo conjunto de ícones desenhados, cada um com uma dica no idioma do jogo.
- Toda versão do jogo agora tem o tutorial, com as mesmas cartas do Clássico. Onde quer que você escolha um deck, inclusive para um torneio ou uma partida amistosa, há um botão "Coleção" para montar ou importar um deck e voltar. O convite de um amigo espera enquanto você está na coleção.
- Um deck agora é criado no formato Padrão ou Livre e fica com ele. Um deck Livre tem moldura de trepadeiras e não pode ser escolhido numa partida Padrão. Um deck Padrão vira Livre com um botão e só volta a ser Padrão se nenhuma das cartas for Livre.
- Tela de versões do jogo: uma estrela marca suas versões favoritas, cada expansão tem seu próprio fundo e uma linha do tempo no alto mostra todas as versões. Escolha duas versões e toque em "Ver as diferenças", ou percorra pares vizinhos em "Histórico de mudanças". Os filtros de mudanças são caixas de seleção, com a opção pronta "Só mudanças de jogo".
- Cada versão do jogo tem a sua própria Arena: uma campanha em uma versão não impede mais começar a Arena em outra. Na escolha de cartas aparecem as mesmas dicas de uma partida, e a carta escolhida voa para a lista do deck.
- Os torneios pertencem a uma versão do jogo, e cada um tem um modo: Padrão, Livre ou Arena. Num torneio de Arena ninguém traz deck: jogadores e bots montam os seus pelas regras da Arena antes da primeira rodada. Dá para adicionar bots de qualquer nível enquanto houver vagas.
- Cada jogador tem uma imagem, um dos 20 heróis lendários do Clássico (Leeroy, Ragnaros, Ysera e outros). Ela aparece em todo lugar onde um jogador é mostrado, e pode ser trocada no painel de amigos. Numa partida ranqueada, o ranque dos dois jogadores aparece ao lado dos nomes.
- Sob a sua tag aparecem o emblema do seu ranque, o número dele e estrelas de verdade, cheias e vazias. Depois de uma partida ranqueada, uma tela grande mostra a estrela ganha ou perdida, ou o ranque subindo ou descendo. Enquanto o jogo procura um oponente, um portal dourado gira em volta do seu herói e nomes engraçados inventados passam embaixo, até o tambor parar no nome do oponente.
- A lista de amigos mostra quem está online e quando os outros estiveram online pela última vez. Dá para escrever também para um amigo offline, e ele lê a mensagem quando entrar.
- Novos versos de carta: seis comuns (Lareira, Runas, Dragão, Bosque, Forja, Maré) e um para cada expansão, cada um com um grande emblema em relevo sobre um fundo calmo. Nas configurações, aponte para um verso para vê-lo grande (no celular, segure o dedo sobre ele).
- O tabuleiro de uma partida é sorteado entre os da época da versão e de todas as épocas anteriores. A música também, sem tocar a mesma faixa duas vezes seguidas.
- A imagem de uma carta pode ser enquadrada à parte para a sua linha numa lista de deck, e a de um herói para o seu retrato. O Estúdio tem uma escolha de janela para isso.

### Alterado
- O ranking virou a Classificação, com as abas "Ranqueada" e "Arena", e "Padrão" e "Livre" sob "Ranqueada". Não há mais um "Top 100 Lenda" à parte: os jogadores Lenda vêm primeiro na lista, e uma linha marca onde a Lenda termina.
- Na coleção, as setas de página ficam dos lados das cartas, e as páginas seguem de classe em classe até as cartas neutras. Tipo, raridade e expansão são listas onde dá para marcar várias opções.
- A tela do torneio foi refeita: ícones nas abas, nos botões e nas regras, o chat à direita na "Visão geral" e uma contagem regressiva até cada etapa. O painel de administração define quantas partidas de bots de torneio rodam ao mesmo tempo.
- Os botões "Amigos" e "Relatar um problema" ficam juntos no canto inferior esquerdo de toda tela, e numa partida o seu nome aparece acima deles. Os botões da tela de servidores, do saguão e do painel de amigos agora são ícones.
- O registro de alterações abre nas 10 versões mais recentes, e os botões embaixo levam às mais antigas. No painel de administração, o número da versão no canto o abre.
- A interface ganhou relevo. Botões e painéis recebem luz de cima, cartas, lacaios e o deck projetam sombras suaves, uma lâmpada quente fica sobre o tabuleiro, e uma carta sob o cursor gira um pouco e pega um brilho. Em aparelhos fracos, "Efeitos reduzidos" nas configurações desliga isso.
- O deck fica de pé numa fenda da mesa e afina conforme você compra, e a carta comprada sobe da fenda. Uma carta embaralhada num deck voa até lá de onde estava, e cartas destruídas no deck saem dele e queimam. O rastreador de deck mostra as cartas embaralhadas que você conhece, com uma seção para o deck do oponente.
- Uma carta alterada na sua mão cresce um pouco em vez de deixar um rastro verde, cartas que se transformam a cada turno brilham, e as pedras de feitiço mostram quanto falta para a melhoria. Um lacaio que invoca vários lacaios os coloca dos dois lados. Os espectadores veem as duas mãos onde elas ficam na partida.

### Corrigido
- A marca de Venenoso volta a aparecer nos lacaios. "Finalizar Turno" vira uma só vez quando o oponente encerra o turno, e as marcas de Segredo e de missão ficam por cima de um novo herói.
- A música não para mais depois de uma vitória ou derrota, no saguão ou nos torneios. O seletor Padrão/Livre do treino fica na tela, os botões da Arena na partida por código não cobrem mais o canto dos amigos, e os estilhaços de um herói despedaçado mostram o retrato como ele estava na mesa.

## [0.77.1] - 2026-12-01

### Corrigido
- No navegador, jogos e pacotes de mídia voltam a ser baixados de um servidor. Antes o download terminava, mas o pacote não era instalado: "Isto não é um pacote de jogo" e "O download está corrompido".
- Um servidor que você acabou de adicionar abre na hora: "Abrir" leva ao login. Antes "Abrir" não fazia nada até você sair da lista de servidores e voltar.
- No painel de administração, as imagens e sons de um jogo ficam sob esse jogo, recuados. Se o servidor não tem o jogo, o pacote aparece à parte no fim, com um aviso.
- O servidor recusa imagens e sons enquanto não tiver o jogo deles, e diz isso claramente. Um jogo não pode ser apagado enquanto houver imagens e sons dele no servidor: o painel os lista, e eles saem primeiro.

## [0.77.0] - 2026-11-30

### Adicionado
- O servidor agora tem um ranking público para cada versão do jogo: o botão "Ranking" no menu da versão ou no saguão. A aba "Ranqueado" mostra posições, ranks e estrelas, números de Lenda e uma lista à parte "Top 100 Lenda". A aba "Arena" mostra a média de vitórias, a melhor campanha, campanhas de 12 vitórias e o número de campanhas. Sua posição fica no topo, sua linha fica destacada e a lista avança de 50 em 50.
- Agora só você vê o nome da sua conta. Em amigos, chats, partidas, torneios, replays e no ranking, os outros jogadores veem a sua tag. O servidor dá uma para você, e dá para trocá-la no painel de amigos.
- As imagens, sons e músicas de um jogo agora podem vir em pacotes de mídia separados. Clássico é o jogo em si (as regras de cada versão, nossos sons e músicas) e o pacote de mídia "Clássico: imagens e música" (a arte das cartas, os fundos e tabuleiros de cada expansão, a música livre). Os dois vêm com o jogo.
- Um pacote de mídia é instalado de um arquivo ou de um servidor. Suas imagens, sons e músicas entram na escolha do jogo, na biblioteca de jogos e na lista de jogos de um servidor. Apague-o e o visual dele some. Sem pacotes de mídia o jogo desenha as cartas sozinho. Um servidor recebe e distribui pacotes de mídia como faz com jogos, e mostra cada um sob o seu jogo.

### Alterado
- Jogos grandes (Clássico com todas as versões) não travam mais o navegador: antes, ao entrar pela primeira vez no Clássico, a página parava por cerca de 37 segundos. A escolha da versão, os decks, os modelos de um deck novo e a primeira verificação de um deck agora abrem em fração de segundo em vez de 2–6 segundos.
- No computador e no Android um jogo instalado é descompactado uma vez em segundo plano (a etapa "Descompactando" na janela de instalação, visível em qualquer tela) e depois é lido da sua pasta. O arquivo do jogo continua lá. Jogos instalados antes são descompactados sozinhos no primeiro início do novo cliente. Um servidor também descompacta cada jogo uma vez ao lado do seu armazenamento; o download continua sendo o arquivo do jogo.
- "Relatar um problema" agora é um ícone ao lado do botão de Amigos. Ele está em toda tela (menus, partida, assistir à partida de um amigo, replays), e o botão de Amigos não o cobre mais. O número de respostas não lidas aparece no próprio ícone.

## [0.76.0] - 2026-11-28

### Alterado
- O jogo agora tem dois jogos: Clássico (todas as versões de 2014 a 2019 em um pacote) e Neon. Os pacotes separados (Clássico 2014, Naxxramas e as expansões) saem do jogo e do servidor; as partidas e decks antigos deles ficam no banco de dados do servidor.
- Clássico abre na tela "Versões": as versões por época, cada uma com sua data e o que mudou. "Jogar nesta versão" a abre como um jogo próprio, com seu menu, modos, Arena, ranking e decks; lá dentro não dá para trocar de versão — "Sair da partida" volta à lista. "Comparar versões" também fica ali, localmente e num servidor.
- Cada versão tem a cara da sua expansão: o menu, a coleção, o tabuleiro e as telas de vitória, derrota e empate. Cada imagem, som e fonte é guardado uma vez no pacote.
- Os decks são de cada versão; seus decks antigos do Clássico (no aparelho e no servidor) são copiados uma vez para a versão de maio de 2014. Um torneio é criado numa versão e num modo. Um jogador pode ter até 1000 decks num servidor em vez de 100.

## [0.75.0] - 2026-11-26

### Adicionado
- ClassicHS Studio, um editor de cartas: um aplicativo à parte para computador e navegador. Comece seu próprio jogo ou abra uma cópia de um pacote instalado: nomes em 8 idiomas, regras, imagens, música e sons do jogo, classes com heróis e poderes heroicos, conjuntos, raridades, tipos e decks prontos. Um jogo pode ser verificado com bots, salvo como .cardpack, instalado no jogo, enviado a um servidor e testado numa partida contra o bot. As mudanças se salvam sozinhas.
- Cartas no Studio: um formulário com os valores, tipo, raridade, classe (ou várias), conjunto e palavras-chave, o nome e o texto em 8 idiomas com destaque, a imagem com enquadramento, sons e falas próprios; a carta e o lacaio no tabuleiro aparecem na hora, como o jogo os desenha.
- Efeitos feitos de blocos "quando, em quem, o que fazer": Grito de Guerra, Último Suspiro, Combo, Segredos, auras, início e fim do turno, ataque e dano, 19 ações (dano, cura, compra, evocação, bônus, Congelar, Transformar, Descobrir e mais). O Studio escreve o script Lua e sugere o texto da carta; o script pode ser editado à mão.

## [0.74.0] - 2026-11-26

### Adicionado
- Subservidores: um servidor hospeda muitos servidores de jogo, cada um no seu endereço `/s/<nome>` com seus jogadores, jogos, rankings, torneios, chats, replays e configurações. Uma conta só vale em todos os subservidores. Um convite de administrador cria um subservidor novo; o superadministrador define a cota de subservidores e os limites (jogadores, pacotes, armazenamento), o administrador de um subservidor só pode baixá-los. A página "Servidores" do superadministrador: lista, suspensão, disponibilidade, entrar no painel de qualquer subservidor, exclusão. Uma biblioteca de jogos comum a todos os subservidores mais os jogos próprios de cada um.
- Papéis e permissões em vez de "admin ou não": superadministrador, administrador, moderador, observador e papéis próprios feitos de permissões. Cada ação de administração verifica sua permissão, a página "Papéis" os concede, o registro mostra quem mudou o quê e quando.
- Relatos de problemas pelo jogo: um botão com o número de respostas não lidas, uma captura de tela (até 10 MB) e uma mensagem de voz (até 1 minuto), enviados no próximo login quando offline. "Meus relatos" é a conversa com o administrador, aberta ou fechada. O painel tem a lista com não lidos, a conversa com imagens e voz, Resolvido, Rejeitado, juntar duplicados, excluir e limpar os antigos, exportar um ou muitos em zip ou JSON e "Copiar para um agente".
- Chats de torneio: um chat comum na lista de torneios e um por torneio, marcas "admin" e "criador", uma mensagem apagada por um moderador fica como "apagada por …", o chat de um torneio fecha 10 minutos depois do fim. O painel mostra os chats e escreve neles. Chats e mensagens privadas ficam guardados 2 semanas; o superadministrador define o prazo (ou ilimitado).

### Alterado
- O endereço de um servidor no jogo pode ter caminho (`https://servidor/s/nome`).
- O treino lembra Padrão ou Livre; os replays guardam o formato; "Comparar versões" não conta mais a marcação do texto como mudança.
- O servidor conta a memória dos conjuntos de regras (448 MB) em vez do número deles.

### Corrigido
- Bênção da Sabedoria compra uma carta por bênção, não duas. Força da Natureza não pode ser jogada com o campo cheio. Gélido Lamento traz de volta o lacaio do seu último golpe. C'Thun trazido de volta por Redenção ou Ressurreição recebe todos os bônus dos cultistas.

## [0.73.0] - 2026-11-26

### Adicionado
- Um jogo novo, "Hearthstone 2014–2019: todas as versões": um pacote com as 58 versões do jogo, do lançamento em março de 2014 a julho de 2019. Cada versão tem suas cartas, poderes heroicos e fichas, os textos daquele patch em 8 idiomas e suas regras: Soltar os Cães por 2 no lançamento, os enfraquecimentos de Leeroy Jenkins, Comandante Brado Guerreiro, Yogg-Saron e Inervar, a ordem antiga de dano de Golpe Amplo, os líderes murlocs antes e depois do 6.2, Marin, a Raposa e SN1P-SN4P entregues antes das suas expansões, e muito mais.
- A escolha de versão na biblioteca: versões agrupadas por época, cada uma com sua data e o que mudou. "Comparar versões" mostra cada carta que difere entre duas versões quaisquer: à esquerda como na primeira, à direita como na segunda, as mudanças circuladas em vermelho; depois as cartas adicionadas e removidas, com filtros por classe, mudança e nome.
- Padrão e Livre a partir de Sussurros dos Deuses Antigos: os conjuntos de cada formato da sua época, uma partida Padrão cria só cartas aleatórias Padrão, decks Livres são marcados, o editor de decks filtra por formato. A Arena de cada versão oferece as cartas e banimentos da sua época. Cada versão tem seus decks do HearthPwn — 2370 no total.
- Partidas no servidor: a tela "Jogar" escolhe a versão e o modo. Cada versão e cada modo tem seu ranking e seus oponentes.
- As ferramentas de depuração conhecem todas as mecânicas: o editor de cena aceita cartas de herói, qualquer poder heroico, missões, palavras-chave e marcadores com número, bônus e o Último Suspiro de outra carta em qualquer carta. Cada carta tem cenários — genéricos e mais de seiscentas interações difíceis de todas as expansões — com marcas passou / falhou e um percurso pelo jogo inteiro carta por carta; as marcas exportam em JSON.
- A imagem de uma carta pode ser movida e ampliada dentro da sua janela: art/<conjunto>/framing.json de um conjunto de imagens, seguido onde quer que a imagem apareça.
- O ranqueado de cada versão segue as regras da sua época: estrelas por rank, bônus por sequência de vitórias, ranks mínimos, reinício de temporada (a partir de 2018: 4 ranks abaixo do melhor, nunca abaixo de 20 depois de chegar ao 15), os ranks de novato 50–26 a partir de outubro de 2018; os nomes dos ranks como o jogo tinha. A Arena vai sempre até 12 vitórias ou 3 derrotas. A Arena das suas versões ganha as 28 cartas de Tavernas do Tempo e 9 cartas da BlizzCon, e a partir do patch 14.2 Zayle, Manto Sombrio, com seus cinco decks.

### Alterado
- Um jogo de um servidor, de um arquivo ou do oponente por código instala em segundo plano e não trava mais em 99%: verificar um pacote de 60 MB leva uma fração de segundo em vez de 7–19 segundos. Enquanto isso, dá para sair da tela ou jogar uma partida; uma caixinha em cada tela mostra a etapa. Ao enviar seu próprio jogo a um servidor, e no painel de administração, aparecem as etapas do servidor.
- Celulares e dobráveis: cada tela aparece inteira em qualquer tamanho e após cada dobra, abertura ou giro; os menus não rolam mais como uma página da web.
- Enquanto a mesa ainda mostra o turno do oponente, o seu lado não entrega nada: nenhuma carta destacada, o botão continua "Turno do oponente"; tudo acende junto depois das animações.

### Corrigido
- Histórico da partida: um lacaio Magnético que se funde ganha uma linha própria ("… se funde com …") em vez da palavra "fuse".
- Texto de cartas sem diagramação escrita: uma linha só de palavras-chave fica na sua própria linha, como no jogo (Zilliax não põe mais "Magnético" na mesma linha que "Escudo Divino").
- Os jogos separados ganham as correções achadas ao montar as versões: o Canhão de Navio dispara depois do Grito de Guerra do pirata, a Sombra do Nada não se destrói mais, Palavra de Poder: Glória cura quem a lançou, o Broto é carta de druida, o Chamanévoa melhora também o deck, Tiro Certeiro vê a Ovelha da Poção de Metamorfose, e a Escuridão não conta mais para os Gigantes da Selva.

## [0.72.2] - 2026-11-20

### Alterado
- Novas versões saem mais rápido: a compilação no GitHub volta a usar seu cache de bibliotecas Rust, os testes do jogo rodam enquanto as versões para macOS e Windows são compiladas, a tag de versão não compila mais o jogo uma segunda vez e o servidor baixa sua atualização direto do GitHub.

## [0.72.1] - 2026-11-20

### Adicionado
- Painel de administração, Jogos: dá para marcar pacotes (um a um, uma lista inteira ou todos) e excluí-los juntos. A confirmação lista o que será excluído; um pacote que não pôde ser excluído continua marcado e a mensagem diz o motivo.

### Corrigido
- Supercolisor: depois do golpe do herói, o lacaio ataca um vizinho, com dano nos dois sentidos. Antes esse ataque nunca acontecia. Histeria Coletiva agora faz um ataque de verdade também contra lacaios aliados, então efeitos de ataque e segredos são ativados.

## [0.72.0] - 2026-11-19

### Adicionado
- Ringue do Rastakhan 2018 (4 de dezembro de 2018): Massacre pelo dano excedente no seu turno, um loa e um espírito para cada classe, Zul'jin lança de novo cada feitiço jogado, o Sangue Corrompido de Hakkar nos dois decks; os quatro novos cards clássicos de novembro de 2018.
- Projeto Cabum 2018 (7 de agosto de 2018): lacaios Magnéticos que se fundem a Mecanoides, cards Ômega para 10 Cristais de Mana, Projetos para os dois jogadores, o Dr. Cabum com um novo Poder Heroico a cada turno, os decks de Rojão, bombas no deck do oponente.
- Ascensão das Sombras 2019 (9 de abril de 2019): Feitiços Duplos voltam à mão mais uma vez, Planos crescem a cada turno na mão, Servos com pequenos Gritos de Guerra, os vilões da Liga do M.A.L.: Rafaam transforma sua mão e seu deck em lacaios lendários, Hagatha monta um Horror com dois feitiços, Lazul revela cards da mão do oponente.
- A mesa mostra onde um efeito acerta. Quando cards na mão são melhorados, uma faixa de luz passa pela mão e setas sobem sobre os cards. Um efeito no deck faz o deck crescer e um anel brilhar sobre ele. Um Poder Heroico novo ou mais barato se ilumina no seu lugar.
- Um card embaralhado em um deck (o seu ou o do oponente) voa para esse deck a partir do que o mandou: o feitiço jogado, um lacaio, um herói, uma mão ou o outro deck. Um card adicionado à mão também voa da sua origem: Roubar pega cards do herói do oponente, um card criado por um lacaio sai do lacaio. Um card que você não pode ver voa virado para baixo.
- Justa: um card sai de cada deck, cada um com o nome do dono e o custo em destaque ao lado. O card vencedor se ilumina, o perdedor escurece, e depois os dois voltam para os decks.
- Os efeitos de Início de Jogo aparecem na mesa. O card de Baku, a Devoradora da Lua, ou de Genn Greymane voa para o Poder Heroico, que se ilumina, novo ou mais barato. Cinco lacaios lendários voam do card do Príncipe Malquezaar para o deck, e o histórico tem uma linha para ele.
- Um feitiço com alvo, enquanto você mira, vira um redemoinho de luz do seu elemento no começo da seta. Se voltar para a mão, vira card de novo. O oponente continua vendo só a seta saindo do verso do card.
- Um Segredo que dispara aparece grande logo acima do seu lugar: o verso cresce e vira o card, com o som de revelação do próprio Segredo.
- O botão Encerrar Turno vira para o outro lado quando o turno passa para o oponente e de volta.
- O histórico tem linhas para melhorias em cards ocultos: "3 cartas do deck do oponente recebem +1/+1".
- Com o celular na vertical, o jogo pede para girá-lo. Na horizontal, todas as telas exceto a partida ocupam toda a largura com o texto maior, e o que não cabe na altura rola com o dedo.

### Alterado
- Os ícones de ataque, vida, armadura e durabilidade ficam nos cantos do card e saem um pouco da borda, e a espada do ataque aponta para fora. O texto ganha cerca de um quinto a mais de espaço. Os textos dos cards são ajustados de novo: maiores onde cabem, quebrados por palavras e com as linhas mais juntas quando não há outro jeito. Nenhum texto de nenhum jogo sai mais da moldura nem fica sob os ícones, na mão, na troca de cards ou no card grande. A gema de raridade não cobre mais o nome, e o número de cópias no editor de deck fica sobre uma placa escura.
- O card grande mostra só os seus próprios cards relacionados: num item não identificado, as suas quatro versões. Se forem mais de seis, giram devagar como uma roda vista de lado. Cards de três classes têm uma marca com as classes no canto superior direito em vez de uma linha abaixo do card. A cópia do Eco fica envolta em chama cinza em vez de escurecida, e o texto se lê como o de qualquer card. Um Poder Heroico passivo, como o de Hagatha, não mostra mais custo.
- Os números dos cards na mão são coloridos como no tabuleiro: Ataque e Vida acima dos impressos em verde, abaixo em vermelho, e piscam quando mudam. O custo de um Poder Heroico fica verde quando fica mais barato e vermelho quando fica mais caro. O Ataque de uma arma abaixo do impresso agora é vermelho.
- Dano e congelamento chegam no mesmo momento: Seta de Gelo, Cone de Frio, Nevasca e o golpe de um Elemental da Água acertam e congelam juntos.
- Novo congelamento: cristais de gelo crescem sobre o retrato a partir da borda, há geada no contorno e brilhos correm pelo gelo. Quando um lacaio ou herói descongela, o gelo derrete.
- O treino tem três passos: o baralho, o adversário e depois a dificuldade do bot numa lista da mais fácil à mais difícil, cada nível com um desenho da sua força. Um baralho novo começa com a escolha do herói pelo retrato, numa grade de três por três. A janela da partida do torneio se recolhe num botão no alto da tela e abre de novo a partir dele. Ela não cobre mais o jogo, nem o mulligan nem o resultado.
- O Luniscante da Selva volta a ser uma Fera nos jogos de A Liga dos Exploradores a O Bosque das Bruxas, como no Hearthstone até o patch 11.4 (2018). Ele não tinha tipo, e as cartas que procuram Feras não o contavam.

### Corrigido
- Uma partida no servidor (ranqueada, casual, Arena, contra um bot) não congela mais depois de uma escolha que não muda nada à vista. Acontecia com a Adaptação do Filhote Raivoso depois do ataque: escolhendo Provocar, Fúria dos Ventos ou Escudo Divino, o jogador não conseguia fazer nada até o cronômetro encerrar o turno.
- Na tela "Jogos", o painel da direita com a descrição do jogo rola, e os botões "Jogar este jogo" e "Excluir" ficam abaixo dele, sempre visíveis. Com uma descrição longa eles saíam pela borda de baixo da janela, no celular também.
- A música de um lacaio lendário ao ser jogado agora segue o volume dos efeitos sonoros, não o da música. Com a música baixa ela mal se ouvia sob os sons da carta, e com a música desligada não tocava.
- A música de um lacaio lendário volta a tocar quando ele é jogado em um jogo com seus próprios sons originais. Enquanto nenhum conjunto de sons era escolhido à mão, tocava o gerado: as falas dos cards eram ouvidas, mas não a música dos lendários nem os sons próprios dos cards. Agora o conjunto de sons original do jogo toca até você escolher outro.
- As telas fora da partida ficaram mais arrumadas. Na biblioteca de jogos cada jogo tem seu próprio bloco com imagem e nome, e embaixo o nome completo com o ano e o tamanho do arquivo no idioma da interface; um erro ao adicionar um arquivo aparece inteiro. Os avisos quebram em várias linhas, fecham com um X e aparecem também sem login em um servidor. O painel de amigos, o chat e as janelas do servidor não deixam mais a tela de trás aparecer, e uma tag salva aparece no painel na hora. Erros de login, os resultados da verificação de um pacote e um endereço de servidor errado são explicados no idioma da interface. Nos replays nomes longos terminam com reticências, e “Assistir” fica desligado para um jogo que não está no aparelho, com uma dica dizendo o que falta.
- Os títulos dos jogos agora usam Alegreya SC. Na fonte antiga o 1 parecia um I e “OO” se fundia em anéis; a nova tem cirílico, então os títulos em russo ficam como os em inglês.
- No navegador, o jogo não ocupa mais cada vez mais memória a cada partida. Cada música tocada ficava para sempre na memória da página, cerca de 30 MB por partida, e depois de algumas horas de torneio o navegador ficava lento. Além disso, a lista de torneios não redesenha mais todas as linhas a cada quadro, e a página de um torneio, enquanto bots jogam nele, se atualiza no máximo uma vez por segundo.
- Nomes longos não são mais cortados nem invadem o texto ao lado. O nome do herói na lista de baralhos, o do adversário na Arena e o nome do jogo no topo do lobby deslizam devagar de um lado para o outro, a descrição de um baralho pronto quebra em linhas e o código do baralho na janela de exportação aparece inteiro. As janelas dos baralhos têm fundo próprio, e um erro de importação fica na própria janela. As cartas oferecidas na Arena não cobrem mais a linha das regras, o resultado da última partida ranqueada não fica mais nas telas da Arena, o interruptor "Tela cheia" aparece bem também desligado, a dica do tutorial se lê também na mesa clara e o nome do jogo na página de um torneio está traduzido.
- A mesa da partida está mais organizada. A missão e os segredos ficam em semicírculo acima do retrato do herói, e o contador da missão não fica mais sobre a moldura. O contador de mana tem seu próprio fundo à frente da mão, e a última carta não esconde mais os números. "Desistir da partida?" abre em uma janela própria, a mesa não aparece mais através da imagem do resultado, o botão "Turno do oponente" fica dentro da janela e a contagem regressiva da troca de cartas está maior. Um segundo clique direito ou toque fecha os emotes. Uma carta com mais de seis dicas faz elas girarem devagar, de baixo para cima. Nomes longos na janela de um turno do histórico passam para uma segunda linha.
- Espectador e replays. O relógio da partida mostra ao espectador o tempo desde o início, não 0:00. No lugar da faixa "Espectador" há um olho abaixo do botão de amigos: toque nele para ver quem joga contra quem. Um chat recolhido durante a partida é estreito e fica ao lado do nome do jogador, sem cobrir a mão. No visualizador de replays a barra de baixo mostra o turno, os nomes e o resultado, e o nome do jogador ao lado da mesa quebra por palavras. Um nome novo no servidor ou no perfil agora tem no máximo 16 caracteres; nomes antigos mais longos aparecem com "…".

## [0.71.1] - 2026-11-13

### Corrigido
- A partida não congela mais por meio minuto nos jogos grandes, como O Bosque das Bruxas, na primeira vez que um card causa dano ou cura (acontecia com o Bibliotecário Kobold ao atingir o próprio herói) ou quando um card sem imagem precisa ser desenhado. O jogo planejava então as imagens desenhadas de todos os cards de uma vez; agora isso leva um instante.

## [0.71.0] - 2026-11-12

### Adicionado
- Um contador de quadros por segundo: a opção "Contador de FPS" nas configurações (desligada por padrão) mostra os quadros em letra pequena no canto superior esquerdo de cada tela.
- Som Opus: todos os sons, falas e músicas dos pacotes agora são Opus, e o jogo os toca em todas as plataformas, inclusive no navegador. Mais qualidade: voz 48 kbps, sons 96 kbps, música 128 kbps.
- Os pacotes podem dar às cartas sons por função: mirar (toca enquanto se escolhe um alvo), projétil, impacto, ativação, revelação de um segredo, progresso de uma missão, quebra de uma arma; música para a mão inicial, a vitória e a derrota. Uma carta sem som próprio usa o comum.

### Corrigido
- A música do menu voltou ao jogo compilado: ela ficava fora das versões.
- O Poder Heroico, a revelação de um segredo, o progresso de uma missão e o início do turno voltaram a soar na partida; o som "seu turno" toca só no seu turno.

## [0.70.0] - 2026-11-12

### Adicionado
- **Onze jogos novos, as expansões depois de Naxxramas.** Cada um tem todas as cartas dos jogos anteriores (Básicas, Clássicas, Naxxramas e os seguintes, em ordem), e cada carta é como era no dia do lançamento da expansão: custo, atributos, raça, textos em 8 idiomas. Cada jogo tem seus modelos de deck do meta da época (de 10 a 19), bots que o jogam, visual próprio e um símbolo de expansão.
- Goblins vs Gnomos 2014 (cartas de 8 de dezembro de 2014): Mecanoides, peças sobressalentes, Megafúria dos Ventos, Cabeça de Mimiron.
- Montanha Rocha Negra 2015 (2 de abril de 2015): Dragões e cartas "se você tiver um Dragão na mão", Imperador Thaurissan, Nefarian.
- O Grande Torneio 2015 (24 de agosto de 2015): Inspirar, Justas, Poderes Heroicos aprimorados.
- A Liga dos Exploradores 2015 (12 de novembro de 2015): Descobrir, Reno Jackson, Brann Barbabronze.
- Sussurros dos Deuses Antigos 2016 (26 de abril de 2016): C'Thun e seus rituais, N'Zoth, Yogg-Saron e as doze mudanças de cartas Clássicas daquele dia.
- Uma Noite em Karazhan 2016 (11 de agosto de 2016, a primeira ala): os portais, Medivh, o Guardião e Atiesh, Príncipe Malquezaar, Barnes.
- Gangues de Geringontzan 2016 (1º de dezembro de 2016): Golens de Jade, Kazakus, cartas de três classes ao mesmo tempo.
- Jornada a Un'Goro 2017 (6 de abril de 2017): Missões e suas recompensas, Adaptar, Elementais, lacaios dormentes.
- Cavaleiros do Trono de Gelo 2017 (10 de agosto de 2017): as cartas de herói dos Cavaleiros da Morte, Roubar Vida, uma Zumbifera feita de duas Feras.
- Kobolds & Catacumbas 2017 (7 de dezembro de 2017): lacaios direto do deck para o tabuleiro, Pedras de Feitiço que crescem, armas lendárias.
- O Bosque das Bruxas 2018 (12 de abril de 2018): Eco, Rapidez, cartas para decks só de custo par ou só de custo ímpar (Genn e Baku).
- Os jogos novos não estão nas versões do cliente, então os aplicativos para computador, Android e navegador não cresceram. Baixe um jogo de um servidor ou instale o arquivo ClassicHS-x.y.z-<jogo>.cardpack da página da versão. Cada jogo é independente e não precisa de nenhum outro: ele traz as imagens das cartas antigas, e as cartas novas têm imagens desenhadas simples.
- Cartas na mão cuja condição vale agora brilham em amarelo: Combo, "se o seu deck não tiver cartas repetidas", "se você tiver um Dragão na mão" e outras.
- As cartas das expansões mostram o símbolo da expansão, também ao lado da carta grande; a coleção tem um filtro por expansão.
- O tabuleiro e o histórico da partida mostram as mecânicas novas: uma Justa com uma carta de cada deck, o progresso de uma Missão ao lado do herói, lacaios dormentes, um turno extra, cartas de herói com a sua Armadura, Roubar Vida, cartas de várias classes.
- No seu próprio pacote local com sons, as cartas lendárias têm música própria: ela toca quando a carta é jogada, e a música de fundo abaixa enquanto isso.

### Alterado
- O pavio do turno queima em direção ao botão Finalizar Turno, como no Hearthstone.
- Cada lado tem no máximo 5 Segredos, como no Hearthstone desde 2014. Um sexto Segredo não pode ser jogado da mão, o Cientista Louco com cinco deixa o Segredo no deck, e a Mística de Kezan destrói um Segredo em vez de roubá-lo.
- Um pacote pode ter até 1 GiB (2 GiB descompactado), no cliente e num servidor, inclusive o pacote de um jogador. O servidor lê o pacote do disco em partes e nunca o guarda inteiro na memória.
- O servidor instala os jogos que traz em segundo plano: depois de uma atualização ele aceita jogadores na hora, e um jogo novo aparece na lista assim que passa na verificação.

### Corrigido
- Um bot que não consegue fazer a jogada (por exemplo, depois de um erro no script de uma carta) não a repete mais sem fim: ele para com um único erro.
- O texto alemão do Poder Heroico aprimorado do Paladino no Clássico não mostra mais colchetes vazios.

## [0.67.0] - 2026-11-11

### Adicionado
- Bots nos torneios: o criador adiciona bots de um nível escolhido (Fácil, Médio, Difícil, Muito difícil — dois de cada no servidor) até o limite de jogadores e pode tirá-los. Os bots trazem decks do jogo, aceitam suas partidas, banem, escolhem um deck e jogam cada jogo até o fim; suas partidas correm ao mesmo tempo. O criador sempre pode assistir às partidas do torneio; os replays ficam guardados. Um bot ocupado em outro torneio só fica livre quando aquele termina.

## [0.66.0] - 2026-11-10

### Adicionado
- Painel de administração, página de um jogador: por jogo — a patente (patente, estrelas, Lenda, sequência, MMR ocultos; voltar ao início da temporada), as configurações do jogo, os decks (cartas, copiar o código, adicionar por um código conferido pelas regras, renomear, apagar, copiar para outro jogador); a corrida da Arena (vitórias, derrotas, reiniciar, encerrar); a tag. As mudanças chegam na hora ao jogador se ele estiver online e vão para o registro. O código de um deck (formato do Hearthstone) pode ser copiado onde o painel mostra decks: estatísticas, página de uma partida, participantes de um torneio.

## [0.65.0] - 2026-11-10

### Adicionado
- Muito difícil no servidor: os bots do admin podem jogar nesse nível, e uma Lenda na ranqueada que espera muito por um oponente recebe um bot automático Muito difícil em vez do Difícil (3 segundos por decisão no servidor).

## [0.64.0] - 2026-11-10

### Alterado
- O bot Muito difícil do treino está mais forte: ele busca um plano para o turno inteiro (busca em feixe), olha a resposta do oponente e o próprio turno seguinte, e julga as posições com um modelo aprendido em 2000 partidas. Vence 60% das partidas contra o Difícil (400 partidas com 19 decks) e 72% contra o Médio. Como antes, pensa até 6 segundos por decisão e termina 10 segundos antes do fim do turno.

## [0.63.0] - 2026-11-10

### Adicionado
- Painel de administração, estatísticas: uma matriz classe contra classe (taxa de vitória da linha contra a coluna, partidas, do vermelho ao verde, espelhos na diagonal, total de cada classe); períodos anteriores para escolher — ontem, qualquer dia passado, semana, mês, ano. As estatísticas diárias de decks e cartas ficam 400 dias; as estatísticas ocupam quase metade do espaço de antes.

## [0.62.0] - 2026-11-10

### Adicionado
- Painel de administração: a versão do servidor no canto de cada página; o painel principal mostra quanto espaço ocupam o banco de dados e o armazenamento de pacotes.
- Painel de administração: o replay de qualquer partida na própria página dela — Play o abre embaixo como no cliente (uma versão web reduzida só com o visualizador de replays; ela busca o pacote do jogo no servidor). Fecha no X ou ao mudar de página.
- Painel de administração: estatísticas no estilo do HSReplay por jogo — taxa de vitória das classes por modo e patente, os 20 melhores decks e os 5 melhores de cada classe, as cartas (em quantos decks, cópias, taxa de vitória dos decks, quanto são jogadas e a taxa quando jogadas, o mulligan: mantida ou trocada), para esta hora, dia, semana, mês, ano e todo o tempo, com gráficos e os nomes das cartas em inglês. Atualizadas após cada partida; as partidas anteriores vêm dos replays.

## [0.61.0] - 2026-11-10

### Adicionado
- Os bots do servidor jogam todos os jogos do servidor, não só Clássico: qualquer jogo incluso ou enviado. Se nenhum oponente for encontrado no tempo definido no painel de administração, vem um bot com um deck dos modelos desse jogo (ou o deck inicial de uma classe) e joga com as cartas dele.
- O treino tem de volta o bot Muito difícil — o primeiro bot difícil: ele pesa cada ação em até 200 suposições das cartas ocultas e todo o turno do oponente. Pensa enquanto restam mais de 10 segundos do turno, depois pega o melhor que achou e termina o turno rápido, então nunca trava nem perde um turno.

## [0.60.0] - 2026-11-10

### Adicionado
- **Um jogo novo, Naxxramas 2014**: todas as cartas Básicas e Clássicas e as 30 cartas da Maldição de Naxxramas com seus marcadores, cada uma como no lançamento da aventura (22 de julho de 2014): Agente Funerário +1/+1, Arrotador de Lama 3/5, Reencarnação por 2, sem a raça Morto-vivo, o Arco de Chifre de Águia só cresce com os seus Segredos (patch 1.1.0.6024).
- Novas mecânicas no motor: Últimos Suspiros duplos (Barão Rivendare), Venenoso (Maexxna), os lacaios mortos no turno voltam (Kel'Thuzad), os feitiços do oponente custam mais (Loatheb), Feugen e Stalagg, Cientista Maluco, Sementes Venenosas, Reencarnação e mais.
- 10 modelos de deck do meta de 2014, bots que jogam Naxxramas, visual próprio (menu, tabuleiro, telas de resultado) e artes 2D simplificadas para as cartas novas; instala como um pacote normal e está no servidor.

## [0.51.0] - 2026-11-10

### Alterado
- As cartas Clássicas e Básicas estão como em junho de 2014 (o último patch antes de Naxxramas), segundo os dados do jogo da época e o histórico da Hearthstone Wiki: Líder dos Défias 2/2; Ruína Funesta causa 2 e evoca um dos seis demônios de 2014; o Arco de Chifre de Águia cresce com qualquer Segredo revelado; a Irmã Risonha custa 3; a Súcubo voltou (não o Espreitador Vil); a Sombra do Nada some no fim do turno; os Mecanoides e Mortos-vivos de 2014 não têm raça; 37 textos e mais de 40 nomes como em 2014 em todos os idiomas.
- Nozdormu funciona: enquanto ele está no tabuleiro, um turno dura 15 segundos — num servidor, no treino contra o bot e no jogo por código (com o pavio).

### Adicionado
- As vozes originais das cartas e heróis no seu pacote local: o som e a fala de um lacaio ao chegar, atacar e morrer, os sons dos feitiços, os emotes e falas dos heróis (mana insuficiente, não pode atacar, início). O pacote é montado localmente (tools/fetch_original_sounds.py, pack.py --sound-set e --voice) e não é enviado a lugar nenhum.
- No seu pacote local de artes: as artes de 2014 das cartas que mudaram depois (Súcubo, Harpia Fúria-dos-ventos, Guardiã de Segredos, Eviscerar, Mordida, Tiro Mortal, Racha-crânio).

### Corrigido
- Os efeitos durante um ataque acontecem no meio do caminho: o ataque para, o Segredo é revelado e age por inteiro (Sacrifício Nobre — o ataque vai para o Defensor, Despiste — para o novo alvo, Armadilha Congelante — o atacante volta para a mão, Vaporizar — o atacante morre no caminho, Armadilha Explosiva), e a cura da Campeã de Veraprata também no meio do caminho.
- O Escudo Divino estoura no mesmo instante em que o atacante recebe o dano.
- A durabilidade de uma arma abaixo da da carta fica vermelha, como vida ferida.
- O Dano Mágico num lacaio tem um novo efeito mágico; um lacaio dormindo solta z verdes; efeitos ocultos (Corrupção e outros) são marcados no lacaio e descritos na carta grande.
- Cartas descartadas voam para cima e queimam; uma carta copiada da mão do oponente sai dessa mão.
- O pacote de um jogador num servidor pode ter até 128 MiB (como no cliente).

## [0.50.0] - 2026-11-09

### Adicionado
- **Torneios** num servidor: qualquer pessoa cria um em «Torneios» no menu do jogo. Formatos: eliminação (uma ou duas vidas, com chave dos perdedores), sistema suíço, todos contra todos, equipes (Scheveningen). Séries Conquest ou Last Hero Standing, de Bo1 a Bo7, com ou sem banimentos. Inscrição, decks de classes diferentes, a chave, colocações com medalhas para os 3 primeiros, abas Próximos, Encerrados, Fechados. Um minuto para cada etapa de uma partida (aceitar o jogo, banir, escolher o deck).
- **Replays**: toda partida no servidor é guardada; as 10 últimas ficam em «Replays» no menu do jogo. Assista avançando por turno e por ação, com as duas mãos visíveis. Exportar e importar um arquivo de replay.
- **Assistir** ao jogo de um amigo: «Assistir» na lista de amigos. Nos torneios, o criador e os jogadores eliminados podem assistir às partidas com as mãos visíveis, se o criador permitir.
- **Cadastro por chave de convite**: o admin liga isso no painel de administração, cria chaves (uma nota, quantos usos) e vê quem entrou com qual chave.
- No painel de administração: a espera até um bot entrar no lugar de um oponente real (de 0 a 10 minutos), as páginas de chaves de convite e de torneios, o download do replay de uma partida.
- Paralaxe no menu principal: a imagem, as partículas e a poeira seguem o mouse ou a inclinação do celular.

## [0.42.2] - 2026-11-05

### Alterado
- Tela sensível ao toque: não dá mais para puxar uma carta direto da mão pequena. O primeiro toque só abre a mão (como na 0.42.0).

## [0.42.1] - 2026-11-05

### Corrigido
- A busca por partida num servidor com um deck guardado no servidor nunca terminava: o servidor recusava o deck por causa de um campo de anotações. Agora o cliente não o envia, o servidor aceita esses decks e uma recusa encerra a busca.
- Partidas num servidor (Arena, ranqueada, casual) travavam quando um lacaio entrava no tabuleiro: os números da resposta do servidor não batiam com os da mesa.
- Um deck cheio não cobre mais o cronômetro da partida: a pilha cresce para baixo.
- Um lacaio solto no tabuleiro durante uma animação fica logo no seu espaço e espera ali, em vez de voltar para a mão.
- Tela sensível ao toque: você pode puxar uma carta da mão pequena na hora, sem tocar antes para abri-la.

## [0.42.0] - 2026-11-03

### Adicionado
- Tela sensível ao toque (Android e navegadores): a mão fica pequena no canto inferior direito; um toque a abre, um toque fora a fecha.
- Tela sensível ao toque: tocar uma carta da mão só a mostra. Uma carta só é jogada se você arrastá-la acima do terço inferior da tela; solta mais abaixo, ela volta para a mão.
- Tela sensível ao toque: todas as listas (decks, coleção, jogos, servidor, amigos, chat, histórico e outras) rolam com o dedo, também quando o gesto começa num botão; um gesto rápido continua rolando.
- Tela sensível ao toque: um toque longo mostra a dica (as cartas de um deck, o seu e o do oponente; por que um deck não pode ser jogado; o que os botões fazem) e funciona como clique direito (os emotes do seu herói).
- Tela sensível ao toque: na coleção e no draft da Arena um toque adiciona a carta; um toque longo só a mostra.

### Alterado
- O deck na mesa fica bem mais grosso com muitas cartas e mais fino com poucas.

### Corrigido
- Um lacaio que você coloca fica no espaço escolhido enquanto o Grito de Guerra age, e não se move depois (antes ele voltava por um instante para a mão e voava de volta).

## [0.41.1] - 2026-11-03

### Corrigido
- “Enviar um jogo” para um servidor agora também oferece sua própria versão de um jogo que o servidor já tem (as mesmas regras, suas próprias imagens): por exemplo, Classic com seu próprio conjunto de arte.

## [0.41.0] - 2026-11-03

### Adicionado
- Um tutorial para Neonfall: seis missões com seus chefes, da primeira carta a todas as mecânicas do jogo, em oito idiomas.
- Adicionar um jogo de um arquivo mostra o que acontece: a leitura do arquivo com uma barra de progresso e depois a verificação.

### Corrigido
- As letras russas não apareciam no pacote Classic: a fonte de títulos dele não tem cirílico. As letras que faltam vêm agora da fonte do cliente, e o título do menu do jogo fica em maiúsculas.
- Um lacaio com Grito de Guerra primeiro pousa na mesa (os outros abrem espaço), depois vem o Grito de Guerra, depois ele se assenta.
- Uma carta comprada por outra carta (Engenheira Novata) vem do baralho, não do lacaio.
- O conjunto de imagens próprio de um pacote importado (montado da pasta do autor) agora pode ser escolhido.

## [0.40.0] - 2026-11-03

### Alterado
- O jogo se chama **Classic Heroes Showdown** (curto Classic HS). Agora é um motor de jogos de cartas: cada jogo é um pacote com suas regras, cartas, visual, música, tutorial e modelos de baralho.
- Um menu novo: Jogar, Configurações, Sair. Jogar → Direto (a biblioteca de jogos, depois o menu do jogo escolhido no visual dele) ou Servidor (conexões, login, a página do servidor com amigos e os jogos do servidor).
- Configurações gerais: idioma, volume, verso das cartas, velocidade da animação, tremor, tela cheia. Conjuntos de imagens e de música são escolhidos por jogo (guardados no servidor no modo servidor); as ferramentas de depuração ficam nas configurações dentro de um jogo.
- Os baralhos ficam por jogo; num servidor são os baralhos do servidor daquele jogo, e os locais podem ser copiados para lá. Não há mais baralhos prontos na lista: um baralho novo começa do zero ou de um modelo do pacote.
- O tutorial e os efeitos de cena (chuva, neve, brasas) agora fazem parte do pacote. O visual de taverna foi para o pacote Classic; o cliente em si tem visual neutro.

### Adicionado
- Ferramentas de pacote na biblioteca: montar um jogo a partir de uma pasta, verificá-lo (arquivos, JSON, scripts Lua com número da linha, imagens, traduções, tutorial), jogar partidas de teste entre bots e instalar.
- O site tem uma seção "Para desenvolvedores": criar seu próprio jogo, scripts de cartas em Lua, referência da API do motor, verificação e testes, um mapa interativo da arquitetura. A página inicial está no estilo Neonfall.
- Na atualização as configurações mudam sozinhas: conjuntos de imagens e música para Classic, servidores para conexões, seus baralhos para o jogo deles.

## [0.32.0] - 2026-11-02

### Adicionado
- Os baralhos podem ficar no servidor de jogo: a marca de nuvem no baralho. O baralho é salvo a cada mudança e aparece nos seus outros dispositivos depois do login.
- Um novo conjunto de imagens "2D simples" para Neonfall.
- Celulares: um toque longo num campo de texto abre um menu (Colar, Selecionar tudo, Copiar, Recortar); a senha do login tem um botão Colar.

### Corrigido
- As jogadas aparecem em ordem, passo a passo: a carta do oponente sai da mão, uma seta mostra o alvo e cada efeito aparece separado (Mísseis Arcanos e Bombardeiro Louco acertam um por um). Funciona nos dois sentidos e também com animação rápida.
- Mulligan: as cartas trocadas vão para o baralho, as novas ocupam os lugares delas, depois aparece a Moeda e as cartas vão para a mão na mesma ordem.
- Android: não dava para colar uma senha copiada no campo de login.
- Enquanto procura uma partida no servidor só Cancelar funciona: outros modos, a Arena, sair e trocar de jogo esperam até a busca ser cancelada.
- A versão web não carrega mais uma versão antiga do cache: uma versão nova é usada num recarregamento normal.

## [0.31.0] - 2026-10-30

### Adicionado
- Treino contra um bot inteligente no nível escolhido: fácil, médio ou difícil. É o mesmo bot do servidor; ele vê só as próprias cartas. Funciona em todas as plataformas e sem internet; o bot pensa em segundo plano e o jogo não trava.
- Servidor: quem espera sozinho 30 segundos na fila ranqueada, casual ou de arena recebe um autobot para uma partida. A força dele segue a classificação oculta do jogador; na arena, as vitórias da campanha.
- Os bots de arena escolhem um herói aleatório entre os três; o bot fácil escolhe cartas ao acaso, o médio quase sempre as melhores, o difícil sempre as melhores para a curva de mana.
- Ao passar o mouse sobre uma carta aparecem as cartas que ela cria ou evoca (fichas, transformações, cartas de Escolha Um, o poder heroico).
- O editor de baralho mostra a curva de mana acima da lista de cartas.

### Corrigido
- Os bots do servidor não travam mais por minutos com a mesa cheia nem perdem por jogadas atrasadas. Uma jogada que chega depois do fim do turno é recusada sem penalidade, o que também protege jogadores com conexão lenta.
- O motor de regras ficou mais rápido: copiar uma partida cerca de 10 vezes, uma jogada 3,5 vezes.

## [0.30.0] - 2026-10-26

### Adicionado
- O jogo por códigos (direto, sem servidor) agora funciona não só no navegador, mas também no Windows, macOS, Linux e Android. Também entre plataformas diferentes, por exemplo navegador contra Android.

### Corrigido
- Firefox: Ctrl+V e Cmd+V não colavam texto nos campos, e um clique num campo abria um menu "Colar". Colar funciona agora, e o menu não aparece mais.

## [0.29.2] - 2026-10-25

### Corrigido
- Android: o app não conseguia acessar um servidor de jogo — entrar, cadastrar-se, jogar online, baixar jogos. Faltava a permissão de internet; agora ela existe e a compilação verifica isso.

## [0.29.1] - 2026-10-24

### Adicionado
- Administração do servidor: um ícone de aba próprio — o bloco dourado com o losango escuro do logotipo.

## [0.29.0] - 2026-10-24

### Adicionado
- Bots no servidor: o servidor põe seus próprios jogadores de Classic para jogar — ranqueado, casual e Arena — para que sempre haja com quem jogar. A administração do servidor tem uma nova página “Bots”: quantos, a força (fácil, médio, forte), os modos, o horário e as pausas; iniciar e parar ao vivo; o que cada um faz, a partida como ele a vê, a última decisão e o registro.
- Os bots jogam limpo: como qualquer jogador, pelo mesmo protocolo, e veem só o próprio lado; avaliam as cartas ocultas do oponente por probabilidades.

## [0.28.4] - 2026-10-24

### Adicionado
- Um novo conjunto de imagens para o Classic, “Fotorrealista”: as 534 cartas em estilo fotorrealista com pouquíssimos detalhes. Escolha em Jogos → Classic 2014 → Imagens das cartas (ou nas configurações).

### Corrigido
- Android: o jogo não trava mais na tela de abertura. A compilação comprimia os jogos embutidos (pacotes) dentro do APK, e o Android levava minutos para lê-los; agora eles ficam sem compressão e o jogo abre em poucos segundos.
- Navegador: Ctrl+V (Cmd+V) em um campo de texto cola o que está agora na área de transferência. Antes, a primeira colagem trazia o conteúdo anterior (ou nada), por exemplo uma senha copiada de um gerenciador de senhas.
- Android: o campo de senha é marcado como senha, então o teclado e o gerenciador de senhas podem oferecer a senha salva; o endereço do servidor usa um teclado de endereços.
- Celulares: o campo de texto sobe acima do teclado na tela; antes o teclado cobria os campos na parte de baixo e não dava para ver o que se digitava. A dica da lista de servidores não fica mais sob o botão “Fechar”.

## [0.28.3] - 2026-10-24

### Corrigido
- Android: a biblioteca de regras do jogo é compilada para páginas de memória de 16 KB (celulares com Android 15 ou mais novo). Esses celulares abriam o jogo em modo de compatibilidade ou não abriam.
- Não há mais servidor padrão: o jogo abre e se joga sem servidor; adicione um depois em Configurações → Servidores de jogo (ou com o botão do servidor em Jogo Online).

## [0.28.2] - 2026-10-23

### Adicionado
- Um novo conjunto de imagens para o Classic, “Pintura simples”: as 534 cartas como ilustrações pintadas com pouquíssimos detalhes. Escolha em Jogos → Classic 2014 → Imagens das cartas (ou nas configurações).

## [0.28.1] - 2026-10-19

### Adicionado
- Um novo conjunto de imagens para o Classic, “Desenho 2D”: as 534 cartas num estilo de desenho animado chapado. Escolha em Jogos → Classic 2014 → Imagens das cartas (ou nas configurações).

## [0.28.0] - 2026-10-16

### Adicionado
- Um jogo novo, Neonfall: cyberpunk na inundada Vesper Arc. Três campeões (Iris Null, Mother Rust, Director Vale), 60 cartas novas, arte, sons, música, fontes próprios e um visual neon. É o jogo padrão do servidor.
- Uma tela «Jogos»: escolher o jogo, seus conjuntos de arte, sons e música, adicionar seu próprio jogo de um arquivo .cardpack (no navegador também), apagar os baixados.
- No jogo direto com códigos, um amigo pode enviar um jogo que você não tem: consentimento, transferência com progresso, verificação de integridade.
- Vários servidores de jogo nas configurações, cada um com seu login e seus amigos. Entrar na mesma conta em outro lugar fecha a sessão anterior («Você entrou em outro dispositivo»).
- O servidor distribui jogos: filas, ranques e Arena por jogo; partida amistosa no jogo próprio de um amigo, baixado com consentimento.
- Uma verificação da assinatura Android: python3 tools/android_keystore_check.py abre uma página que confere os secrets do GitHub e cria uma chave nova.

### Alterado
- O motor não sabe mais nada sobre Hearthstone: o jogo inteiro — regras, cartas, sua lógica num Lua pequeno, textos, arte, sons, ranques, cronômetros — fica num .cardpack. Classic 2014 virou um pacote assim e foi conferido em 7833 partidas gravadas: os resultados batem bit a bit.
- O protocolo do jogo direto é a versão 3: versões antigas não jogam com esta.

## [0.27.1] - 2026-10-15

### Corrigido
- As versões para Windows e Linux voltam a abrir: o módulo de regras agora vai junto do jogo. Windows é um .zip (ClassicHS.exe com o .dll ao lado); o AppImage o traz dentro. As imagens da documentação não vão mais parar no jogo.

## [0.27.0] - 2026-10-15

### Adicionado
- Servidor de jogo: um novo saguão no estilo do jogo — caixas de deck com os heróis, uma chave Normal/Ranqueada, a medalha de ranque com estrelas, um grande botão Jogar; a Arena com o ingresso, grandes retratos de heróis, o draft e a tela da campanha até 12 vitórias.
- O login no servidor é lembrado: o jogo entra sozinho ao iniciar. Enquanto você está conectado, toda tela tem um botão de amigos: quem está online, procurando ou jogando, pedidos, janelas de conversa sobre o jogo e convites que você aceita de qualquer lugar.
- Um novo painel de administração do servidor: painel ao vivo, registro de eventos com filtros (logins, mensagens, jogadas, erros), partidas com suas jogadas em tempo real, contas, conversas; temas escuro e claro.

### Alterado
- Todas as regras do jogo agora ficam em um único módulo em Rust: ele roda dentro do jogo em todas as plataformas (como WebAssembly no navegador) e no servidor; a janela do jogo só desenha. As regras foram conferidas em 7833 partidas gravadas: os resultados batem com o motor antigo bit a bit.
- Partidas pelo servidor: o servidor conduz a partida e envia a cada um só o que ele pode ver — as cartas ocultas do oponente nunca chegam ao seu computador. O cronômetro do turno roda no servidor; depois de uma queda de conexão, você pode voltar à partida.
- Jogo direto com códigos: os dois jogos conferem cada jogada; se divergirem, a partida termina para os dois com a mensagem “algo não bate” (ninguém é banido). Versões antigas não conseguem jogar com esta.

## [0.26.1] - 2026-10-15

### Corrigido
- No jogo baixado para Windows, macOS, Linux e Android, “Jogo Online” agora funciona: dá para jogar por um servidor de jogo. O jogo direto com códigos continua só na versão para navegador.

## [0.26.0] - 2026-10-15

### Adicionado
- Um servidor de jogo (experimental, opcional): Jogo Online → “Por um servidor de jogo”. Uma conta com senha, partidas normais e ranqueadas (os 25 ranques de 2014 e Lenda, estrelas, uma temporada nova todo mês; uma pontuação oculta encontra um oponente do mesmo nível), a Arena até 12 vitórias ou 3 derrotas, amigos por tag, mensagens, convites para uma partida amistosa e bloqueio. O servidor verifica cada jogada com as regras do próprio jogo. O endereço do servidor fica em Configurações → “Servidor de jogo” (ws://localhost:7377 por padrão). O servidor (Rust, pasta server/) não fica hospedado em lugar nenhum: você mesmo o roda; cada versão traz o servidor para Windows, macOS e Linux. O jogo direto com códigos continua como antes.

## [0.25.1] - 2026-10-15

### Corrigido
- Os segredos do oponente aparecem no topo do retrato dele, como os seus (antes, embaixo).

## [0.25.0] - 2026-10-15

### Adicionado
- Versões para todas as plataformas: cada versão ganha uma publicação no GitHub com o jogo para Windows (.exe), Linux (.AppImage), macOS (.zip), Android (.apk) e a versão web (.zip). O site tem o link: “Baixar o jogo”.

## [0.24.1] - 2026-10-12

### Alterado
- Os decks básicos saíram das listas de decks: cada classe tem um deck clássico. Um deck básico só aparece para uma classe sem deck clássico (nenhuma agora). Decks básicos não alterados saem uma vez dos decks salvos; os alterados ficam.

## [0.24.0] - 2026-10-12

### Adicionado
- Configurações → Conjunto de músicas: gerada ou livre (CC0) — músicas de taverna medieval de RandomMind: “Minstrel Dance” no menu, “The Old Tower Inn”, “King's Feast” e “The Bard's Tale” na partida. Os sons continuam os gerados.

## [0.23.3] - 2026-10-12

### Alterado
- O mulligan como no original: as cartas escolhidas voam para o deck, as novas ocupam os lugares delas e ficam na sua frente (“Esperando o oponente…”); quando o oponente escolheu, a Moeda aparece ao lado para o segundo jogador, depois todas as cartas descem para a mão na mesma ordem, e só então a carta do primeiro turno é comprada. A mão sob a tela de mulligan fica oculta.
- O botão do rastreador de deck fica sob o botão do menu e não cobre mais os cristais de mana do oponente.

## [0.23.2] - 2026-10-12

### Alterado
- Uma carta com Combo jogável na mão brilha em amarelo em vez de verde quando uma carta já foi jogada neste turno (o Combo vai funcionar).
- A Moeda sempre chega com a própria animação — gira com luz dourada e vai para a mão —, também quando o oponente terminou o mulligan depois, e para os dois jogadores.

## [0.23.1] - 2026-10-12

### Corrigido
- O botão que silencia o oponente mostra o estado: “Silenciar”, e “Ativar som” enquanto o oponente está silenciado.

## [0.23.0] - 2026-10-12

### Alterado
- Mulligan: depois de “Confirmar”, as cartas novas chegam à mão na hora, sem esperar o oponente, e ocupam o lugar das trocadas — a mão mantém a ordem da tela de mulligan; depois “Esperando o oponente…”. No online tudo continua sincronizado: o embaralhamento do mulligan usa o fluxo aleatório próprio de cada jogador.
- O cronômetro do mulligan online não tem pavio: nos últimos 10 segundos aparecem números vermelhos sob “Confirmar”.
- O que o oponente aponta não apaga mais o seu brilho: o verde ou o amarelo fica, com um leve anel vermelho por fora.
- Uma carta queimada por mão cheia queima só com o shader, sem os triângulos que sobem.

## [0.22.0] - 2026-10-12

### Adicionado
- Uma fila de ordens: a próxima jogada pode ser dada sem esperar a animação da anterior — jogar uma carta, atacar, usar o poder heroico, terminar o turno. As ordens esperam numa fila (marcadas em amarelo) e são cumpridas uma por uma depois das animações, em ordem; se uma ordem é possível é verificado depois das que já esperam. Se uma ordem fica impossível (o turno acabou), a fila é cancelada com um aviso. O tutorial não tem fila.

### Alterado
- O pavio do turno queima sem a linha pontilhada de cinzas atrás.

## [0.21.1] - 2026-10-12

### Alterado
- Jogo online: tudo o que o oponente aponta brilha em vermelho — lacaios, heróis, poderes heroicos, armas, segredos e a carta erguida na mão dele (antes só os lacaios, em branco).

## [0.21.0] - 2026-10-12

### Adicionado
- Regras da Arena: antes dos heróis, o anfitrião escolhe para os dois “Um deck para toda a Arena” ou “Um deck novo a cada partida”; o segundo tem a opção “Os jogadores podem manter o deck em vez de escolher de novo”. Com ela ligada, depois de cada partida cada um escolhe “Montar um deck novo” ou “Manter meu deck”, e o oponente vê que o jogador está decidindo. O convidado espera a escolha e vê as regras; o placar fica visível durante uma nova seleção.

### Alterado
- Arena: cartas lendárias aparecem o dobro (2 % numa escolha normal, 8 % nas escolhas 1, 10, 20 e 30), épicas uma vez e meia mais (7,5 % e 27 %).

## [0.20.1] - 2026-10-12

### Alterado
- As imagens do resultado foram comprimidas: o download volta a cerca de 61 MB (64 MB na 0.20.0).

## [0.20.0] - 2026-10-12

### Adicionado
- A Arena com um amigo online: Jogo Online → Arena. Cada um pega um de três heróis e monta 30 cartas como na Arena de 2014: três cartas de uma raridade por escolha (básicas e comuns contam como uma), rara ou melhor nas escolhas 1, 10, 20 e 30, cartas de classe uma vez e meia mais frequentes, sem limite de cópias. A lista do deck à direita, a curva de mana embaixo à esquerda, o progresso do oponente em cima à direita (herói escolhido ou não, cartas, pronto; nunca o herói nem as cartas). Quando os dois tocam em “Pronto”, começa uma série até três vitórias; depois de cada partida, o saguão com o placar; dá para desistir da Arena ou sair para o menu a qualquer momento.
- O resultado de uma partida do seu lado — Vitória!, Derrota ou Empate — sobre uma imagem semitransparente (online aparecia “Jogador N vence”).

### Verificado
- Empate: um Fogo do Inferno que mata os dois heróis dá empate, e os dois heróis se despedaçam.

## [0.19.5] - 2026-10-12

### Corrigido
- Site: a seção de código aberto mostrava “{tests}” no lugar do número de testes.

## [0.19.4] - 2026-10-12

### Adicionado
- Um link para o site no Telegram, WhatsApp, Discord, Slack e outros mensageiros mostra uma prévia com a captura principal do jogo (uma partida), o título e uma descrição.

## [0.19.3] - 2026-10-12

### Adicionado
- Site: a versão do jogo e um bloco “Novidades” (as últimas entradas do registro no idioma da página), uma seção “Na partida”, perguntas e respostas (requisitos, celulares, onde ficam os decks, jogar offline, instalar como aplicativo, o que o jogo online envia, como relatar um erro), uma seção de código aberto; o link do registro abre o idioma da página; no celular a página não rola mais para o lado.

## [0.19.2] - 2026-10-12

### Alterado
- O site e o README agora batem com o jogo: treino com escolha de deck e herói do bot, dez decks Classic famosos, o repetidor do jogo online, ferramentas de depuração nas Configurações, emotes com as palavras dos heróis, conjuntos de artes e versos; os passos online usam os nomes dos botões do jogo; afirmações antigas foram removidas (nenhum servidor, toda a arte desenhada por código).

## [0.19.1] - 2026-10-12

### Alterado
- Site: novas capturas (histórico por turnos, rastreador de deck, lições antes das missões, ferramentas de depuração; a página russa mostra capturas em russo), textos atualizados e tamanho do download (cerca de 61 MB). No celular, um toque amplia uma carta do leque e dois toques a viram.

## [0.19.0] - 2026-10-12

### Adicionado
- Na primeira execução o jogo pede para escolher o idioma; o do sistema fica destacado.

## [0.18.5] - 2026-10-12

### Alterado
- Dano aleatório em vários alvos (Mísseis Arcanos, Ira Vingativa, Bombardeiro Louco, Rajada de Flechas, Relâmpago Bifurcado etc.) voa um projétil por vez; a vida do alvo cai a cada acerto.

## [0.18.4] - 2026-10-12

### Adicionado
- Esquivo: o lacaio fica envolto numa névoa dourada cintilante, e a palavra tem sua janelinha (feitiços e poderes heroicos não podem escolhê-lo como alvo).

## [0.18.3] - 2026-10-12

### Adicionado
- Cartas queimadas (mão cheia) e dano de fadiga aparecem no histórico à esquerda: um quadro próprio com imagem e explicação ao passar o mouse.

### Corrigido
- Tutorial: o Mestre Cho não pode ser atacado enquanto tiver lacaios.

## [0.18.2] - 2026-10-12

### Alterado
- A síntese de voz foi removida: o jogo não lê mais nomes e emotes em voz alta; as opções Voz e Fala saíram das configurações. As falas dos heróis aparecem como texto em balões com a ponta voltada para o herói.

### Corrigido
- Uma caixa marcada perdia o fundo sob o mouse.

## [0.18.1] - 2026-10-12

### Adicionado
- Editor de cena: zonas de Segredos e Arma, escolha de quem joga primeiro e fichas na lista de cartas.

## [0.18.0] - 2026-10-12

### Alterado
- As ferramentas de depuração foram para as configurações e viraram uma tela com abas: "Cena" (montar uma cena com o mouse: heróis, mana, dano, armadura, mão, mesa, deck; o JSON ao lado; o modo com botões de opção), "Teste de interações" (cenários prontos para cada uma das 534 cartas, 1108 ao todo: escolha carta e cenário e ele roda numa partida real com todos os efeitos e sons), "Teste de cartas" e "Teste de efeitos".

## [0.17.1] - 2026-10-12

### Adicionado
- Na derrota, o retrato do herói explode em estilhaços.
- Os símbolos de raio e veneno ficam parados e pulsam com um som leve quando o efeito dispara.

### Corrigido
- Tutorial: "Próxima missão" abre as explicações numa tela própria; a tela de recompensa não bloqueia mais.

## [0.17.0] - 2026-10-12

### Adicionado
- O histórico à esquerda é separado por turnos ("Turno N" na cor do jogador); ao passar o mouse sobre uma ação vê-se o que ela fez e a quem: dano, cura, bônus, congelamento, silêncio, mortes, evocações, armas equipadas e os gritos de guerra e últimos suspiros que disparou. As cartas ocultas do oponente continuam ocultas.
- O rastreador de deck tem seu próprio botão ao lado do menu: "Seu deck" com imagens, ×2, cartas esgotadas escurecidas e a chance de comprar cada carta; "Jogado pelo oponente", uma lista que cresce com ×2.

## [0.16.2] - 2026-10-12

### Corrigido
- Tutorial: após uma vitória, "Próxima missão" abria as explicações por baixo da tela de recompensa e a tela travava.

## [0.16.1] - 2026-10-12

### Adicionado
- Abaixo do botão "Encerrar turno": o tempo da partida e, online, o tempo restante do turno.
- Tudo na mesa se ilumina sob o mouse; uma arma vira quando não é o turno do seu herói.
- Lacaios e heróis dizem suas falas (ao entrar, atacar, morrer, emotes, início da partida, desistência) quando há gravação; os emotes dos heróis com suas próprias palavras.

### Alterado
- O pavio do cronômetro é um cordão trançado com uma brasa, faíscas e fumaça.
- Uma carta queimada se consome a partir das bordas com uma borda incandescente.
- Golpe no herói: número de dano maior; mais de 5 de dano treme mais forte com um som pesado.
- Um herói que pode atacar brilha mais.

## [0.16.0] - 2026-10-11

### Adicionado
- Menu principal: Jogar abre um submenu com jogo online, treino e tutorial.
- Treino em etapas: escolha um deck numa lista com retratos dos heróis (ou vá aos decks), depois o oponente numa grade 3×3, depois Jogar.
- Jogo online em etapas: nome, deck, Criar jogo ou Entrar; os códigos têm um botão Copiar ao lado.
- Tutorial: missões com os retratos dos chefes; antes de cada missão, explicações ilustradas dos novos conceitos (partes da carta, combate, mana, feitiços, grito de guerra, provocar, investida, último suspiro, poder heroico, congelar, armas).
- Coleção e decks numa só tela: todas as cartas à esquerda com abas de classe, filtros de tipo, custo, raridade e busca; os decks à direita com copiar, exportar e excluir; um deck é editado no mesmo lugar.

### Corrigido
- Jogo online: um repetidor TURN para redes sem caminho direto; o convidado espera até 4 minutos pela resposta do anfitrião e renova os candidatos de conexão todo esse tempo (antes o navegador desistia em poucos segundos).

## [0.15.3] - 2026-10-11

### Adicionado
- A tela de carregamento mostra a versão do jogo.

## [0.15.2] - 2026-10-11

### Alterado
- Os emblemas de classe são simples e planos; a espada da gema de ataque é mais curta, aponta para cima à direita, com o cabo visível embaixo à esquerda; o raio sob o retrato tem metade do tamanho; o frasco de veneno é verde, menor e parado.
- Silêncio: fitas rosas brilhantes envolvem o retrato.
- Último Suspiro: a caveira cresce do lacaio e sobe.
- Um lacaio com grito de guerra primeiro ocupa seu lugar, e então a seta para o alvo sai dele; o clique direito ou levar a seta de volta à mão cancela, e a carta volta para a mão.

### Corrigido
- As faíscas de Dano Mágico às vezes paravam.

## [0.15.1] - 2026-10-11

### Alterado
- As gemas de mana, vida, ataque, armadura e durabilidade estão menores e lisas no centro para ler melhor os números; as marcas sob o retrato estão menores.

## [0.15.0] - 2026-10-11

### Adicionado
- Imagens de interface pintadas: cristal de mana, gota de vida, gema de ataque com espada, escudos de armadura e durabilidade, escudo de Provocar, caveira com ossos, frasco de veneno, raio, emblemas de classe, uma imagem para a fadiga.
- Lacaios venenosos (Naja Imperial, Assassina Paciente) têm um frasco de veneno.
- Uma janelinha de palavra-chave para Enfurecer.
- A carta de um lacaio silenciado mostra o texto riscado com uma cruz vermelha ao passar o mouse.
- A sobrecarga aparece na hora: cadeados laranja sobre os cristais para o próximo turno; um cristal bloqueado mostra um cadeado em vez de uma cruz.
- Uma carta criada por uma carta na mesa (Arquimago Antonidas, Ysera) voa dela para a mão.

### Alterado
- Os brilhos (jogável, selecionado, alvo) ficam sempre do lado de fora de todos os efeitos de uma carta.
- Fúria dos Ventos: rajadas numa órbita inclinada, por trás e pela frente da carta.
- Furtividade: uma névoa através da qual a imagem aparece de leve; Congelado: uma camada de geada e uma borda gelada.
- Os segredos no retrato do herói são redondos: roxos para o mago, verdes para o caçador, amarelos para o paladino.
- As gemas de raridade são redondas, com sombra e brilho.
- O dragão de um lacaio lendário cobre só a parte de cima do oval.

## [0.14.1] - 2026-10-11

### Alterado
- O dragão de um lacaio lendário na mesa se enrola em volta do oval do retrato.

### Corrigido
- No navegador, o primeiro Cmd/Ctrl+V não colava nada em vez do código copiado (código de um amigo, importar deck).
- Jogo online: o tempo com a aba oculta não interrompe mais a espera pela conexão.
- Uma carta na mão pode ser pega clicando abaixo da carta levantada, onde ela estava.
- As janelinhas de palavras-chave voltam a aparecer ao passar o mouse sobre uma carta na mão.

## [0.14.0] - 2026-10-11

### Adicionado
- 10 decks clássicos prontos no menu de decks: Control Warrior, Midrange Shaman, Midrange Druid, Control Priest, Miracle Rogue, Midrange Paladin, Handlock, Freeze Mage, Midrange Hunter, Zoolock. Jogadores com decks salvos os recebem uma vez.

## [0.13.0] - 2026-10-11

### Adicionado
- Mulligan: as cartas trocadas voam para o deck, as novas ocupam seus lugares, a moeda surge girando com luz dourada e depois a mão inteira desce. As cartas marcadas para troca têm um selo vermelho com uma cruz branca.
- Fadiga: uma carta escura com uma caveira e seu dano voa do deck vazio para o herói.
- Uma carta queimada (mão cheia) aparece e pega fogo.
- Passar o mouse sobre um deck também mostra quantas cartas esse jogador tem na mão.

### Alterado
- A mana que a carta sob o mouse gastaria pulsa claramente, se houver o suficiente.
- O brilho de cartas e botões jogáveis é mais estreito e mais forte na borda.

## [0.12.2] - 2026-10-11

### Alterado
- Cartas jogáveis, lacaios, o poder heroico e o botão "Encerrar turno" têm um brilho suave e pulsante em vez de um contorno.

## [0.12.1] - 2026-10-11

### Adicionado
- Passar o mouse sobre uma carta na mão faz piscar os cristais de mana que ela gastaria, se puder ser jogada.

## [0.12.0] - 2026-10-11

### Adicionado
- Efeitos na mesa: feitiços, gritos de guerra, últimos suspiros e efeitos de início e fim de turno lançam projéteis da origem para cada alvo. No impacto, cada lacaio e herói mostra o que aconteceu: uma explosão para dano, faíscas para cura, setas para bônus ou penalidade, um brilho para uma nova palavra-chave, gelo, um anel de silêncio, fumaça de transformação, um portal de evocação, uma caveira de último suspiro, um clarão de grito de guerra, um redemoinho ao mudar de controle, um escudo de armadura.
- Os números que mudam nas cartas crescem por um instante com sua gema.
- A raça da carta (Fera, Demônio, Dragão, Murloc, Mecanoide, Totem, Pirata, Morto-vivo) numa placa na parte de baixo da carta.
- Um lacaio imune brilha em branco com faíscas girando ao redor.

### Alterado
- O escudo de Provocar segue o contorno do retrato.
- "Seu turno" aparece depois dos efeitos de fim de turno.

## [0.11.0] - 2026-10-11

### Adicionado
- Seis versos de carta para escolher nas configurações: Clássico, Horda, Druida, Arcano, Ouro, Noite.
- Laboratório de efeitos na mesa de depuração: qualquer carta na mesa e na mão com suas janelinhas; palavras-chave, bônus, penalidades, auras, dano, silêncio, sono, mudanças de custo e brilhos podem ser ligados e desligados em qualquer um dos 8 idiomas.

### Alterado
- A mesa muda no momento do golpe: números, escudos e mortes aparecem quando o atacante toca o alvo ou o projétil do feitiço chega, não antes. Um lacaio que morre desaparece com seus últimos números.

### Corrigido
- Na versão web havia um retângulo branco no lugar do dragão acima do título do menu.
- As cartas da página do jogo são desenhadas pelo próprio jogo e ficam iguais às do jogo.

## [0.10.0] - 2026-10-11

### Adicionado
- Cada carta agora tem sua própria imagem gerada.
- O texto das cartas foi diagramado à mão para cada carta em cada idioma: as linhas, o tamanho da fonte e a posição. Uma verificação garante que nenhum texto passe da moldura nem invada as gemas; as linhas são equilibradas, os números ficam com sua palavra e as palavras-chave não são quebradas.
- Laboratório de cartas (na mesa de depuração): uma carta nos 8 idiomas ao mesmo tempo, com suas molduras e uma lista de problemas; tamanhos, posição e linhas podem ser alterados e salvos.
- Os lacaios mostram suas mudanças em janelinhas: bônus com a carta que os deu, auras, valores definidos, palavras-chave ganhas, Congelado, Silenciado. Janelinhas de palavras-chave também na coleção e na montagem de decks.
- Cartas lendárias: um friso dourado e reto com um dragão ao longo da borda superior da carta.
- A tela de carregamento com a aparência atual do menu.

### Alterado
- A espada atrás da gema de ataque sai pelo canto superior esquerdo, além da borda da carta, longe do texto.
- Mais contraste nos números das cartas, principalmente em valores aumentados e danificados.

### Corrigido
- O texto em francês de algumas cartas mostrava "|4(point,points)" em vez de "point" ou "points".
- Na página do jogo, a última letra do título não é mais cortada.

## [0.9.0] - 2026-10-12

### Adicionado
- Menu principal: um fundo de taverna gerado com zoom lento, faíscas voando, um título dourado vetorial com um dragão e um brilho que percorre o texto; os botões aparecem um por vez.
- Fundos gerados: a partida é jogada em um tabuleiro de pedra sobre uma mesa de taverna, a escolha de baralho e a coleção ficam em uma biblioteca de taverna, e as demais telas, em uma taverna escurecida.
- Fonte Alegreya para a interface (latino, cirílico, grego) e botões de madeira no estilo da taverna, com cantos arredondados e moldura dourada; campos de entrada arredondados, controles deslizantes dourados.
- Os textos das cartas sempre cabem na moldura: o tamanho da fonte é ajustado por medição para cada carta em cada idioma. Palavras-chave em negrito.
- Caixas com a explicação das palavras-chave ao lado da carta ampliada.
- Uma espada atrás da pedra de ataque, um pequeno dragão gerado nas cartas lendárias.
- O poder heroico vira após o uso; o botão "Finalizar turno" brilha em verde quando não há mais jogadas.
- Filtro de raridade na coleção e na montagem de baralhos.
- Listas de baralhos como no original: uma faixa com o retrato do herói atrás do nome do baralho, uma faixa com a arte da carta na lista de cartas do baralho, o custo em um cristal, o preenchimento do baralho como uma barra.
- O registro de alterações abre no idioma do jogo.
- O jogo pode ser instalado como aplicativo (PWA) e jogado offline após o primeiro carregamento.
- Na página do jogo, as capturas de tela estão em inglês.

### Corrigido
- Intenções repetidas ou frequentes demais do oponente não sobrecarregam mais a mesa; a carta pop-up do histórico não é recriada a cada movimento do mouse; a confirmação do mulligan cede ao cronômetro e à perda de conexão; uma carta arrastada permanece sobre a mesa.

## [0.8.1] - 2026-10-11

### Corrigido (após a revisão)
- No jogo online, o temporizador podia encerrar sozinho o novo turno enquanto a animação da jogada do oponente ainda terminava.
- O clique direito durante o arrasto de uma carta cancela o arrasto sem erros.
- As cartas da mão não são mais desenhadas por cima das configurações, do menu, do mulligan e da tela de fim de partida.
- Um lacaio devolvido à mão ou transformado muda no lugar, em vez de "morrer" com uma nova carta do baralho.

## [0.8.0] - 2026-10-11

### Adicionado
- Mesa como no original: lacaios ovais com pedra de ataque e gota de vida, escudo de pedra da Provocação, dragão dourado sobre os lendários, molduras de cartas com faixa de nome e pergaminho, retratos de heróis em arco com o brasão da classe.
- Efeitos animados na mesa: Fúria dos Ventos, Escudo Divino, Furtividade, Congelamento, sono, gatilhos, Último Suspiro, auras, Enfurecer, dano de feitiços, Silêncio.
- Arrastar cartas: a carta segue o cursor, os lacaios se afastam para abrir espaço de inserção, setas curvas para feitiços, ataques e poder heroico. Escolher com cliques também funciona.
- Animações: comprar carta do baralho, jogar carta (a carta do oponente vira no meio do caminho), voo de feitiços, ataque de lacaios e do herói, poder heroico, morte, retorno à mão, mulligan, revelação de segredo, banner "Seu turno", falas com o herói "falando". O bot espera o fim das animações.
- Mão em leque: a carta sob o cursor sobe e aumenta.
- Baralho junto ao herói: a espessura reflete o número de cartas, o número exato aparece ao passar o cursor.
- Menu de engrenagem no canto superior direito: histórico, deck tracker, configurações, desistir. Emoções com clique direito no seu herói, "Silenciar" no herói do oponente.
- Faixa de histórico à esquerda: imagens das cartas jogadas, a carta aparece ao passar o cursor, o histórico em texto abre com um clique.
- No jogo online dá para ver para onde o oponente está olhando: a carta levantada na mão dele, a seta vermelha dele, o lacaio destacado.
- Imagens das cartas: ilustrações geradas (Codex local), arte original (apenas para jogo local) e conjuntos próprios, qualquer pasta em `art/`; a escolha fica nas configurações. Onde não há imagem, usa-se arte desenhada, única para cada carta.
- Configuração da velocidade das animações: de normal até 4 vezes mais rápida.
- Baralho básico para cada herói na primeira execução.
- Ícones de classe na coleção, na escolha de herói e de oponente; os filtros de custo agora são cristais de mana.
- Página do jogo em 8 idiomas, com imagens das cartas, retratos de heróis, leque de cartas, faíscas e contadores.

### Alterado
- Música nova em estilo de taverna: alaúde e harpa dedilhados, flauta, pad, baixo, pandeiro e shaker, eco e reverberação. O menu tem uma valsa tranquila, e a partida tem três faixas diferentes de 60 a 90 segundos. Cada partida começa com uma faixa diferente da anterior, e quando a faixa termina toca a próxima.
- Cristais de mana no lugar do texto "Mana 3/5".

## [0.7.0] - 2026-10-11

### Adicionado
- Página do jogo no GitHub Pages: https://pycz2.github.io/classichs/ — cabeçalho animado, recursos, galeria de capturas de tela, em russo e inglês; o jogo pode ser iniciado direto na página.
- `README.md` com capturas de tela, recursos, compilação e estrutura do projeto.
- `tools/build_site.sh`: compila o site e publica na branch `gh-pages`.

### Alterado
- O exemplo na mesa de depuração agora é uma posição de vitrine: segredo, arma, Provocação, lacaios lendários, mão cheia.
- As falas em russo do chefe da primeira missão usam o nome oficial "Hogger".

### Corrigido
- Símbolos ausentes na fonte apareciam como quadrados: os ícones dos lacaios (Último Suspiro, gatilho, Silêncio) agora são vetoriais e a seta é ASCII. Um teste verifica que a fonte contém todos os símbolos da interface e das traduções.

## [0.6.0] - 2026-10-11

### Adicionado
- Interface em 8 idiomas: English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski. O idioma padrão é o do sistema; a troca nas configurações é imediata, sem reiniciar.
- Tela de configurações (no menu e na partida): idioma, volume da música, dos sons e da voz, dublagem, tremor de tela, tela cheia, nome do jogador.
- Arte vetorial para cada carta, herói e poder heroico: um motivo conforme o nome, a raça, o tipo e a classe (fogo, gelo, yeti, ovelha, murloc, arma e outros).
- Sons dos eventos da mesa e duas melodias (menu e batalha); todos os sons são sintetizados, sem arquivos externos.
- Dublagem com a voz do sistema no idioma da interface: nomes de lacaios lendários e de novos heróis, emoções, falas dos chefes do tutorial.
- Registro de alterações: clicar na versão no canto do menu abre todo o histórico de alterações do jogo.
- Deck tracker na partida: o seu baralho, as cartas restantes com a chance de comprar cada uma em seguida, as cartas que o oponente jogou. Cada visão pode ser ocultada; a escolha é lembrada.
- Temporizador de turno no jogo online: 75 segundos, nos últimos 15 segundos o pavio queima; quando o tempo acaba, o turno termina sozinho.

### Alterado
- O histórico de turnos marca o início do turno pelo evento, não pelo texto; o painel de histórico não pula para baixo enquanto o jogador lê entradas antigas.
- Os motivos de dessincronização e o nome padrão do jogador agora são traduzidos.

### Corrigido
- O botão "Desistir" não virava "Menu" após o fim da partida.

### Corrigido (após a revisão)
- O histórico de turnos mostra os novos turnos depois de aberto.
- A troca de idioma na partida também muda os títulos do deck tracker e do histórico, o nome do bot e as janelas abertas.
- Textos longos de cartas não saem mais da moldura.

## [0.5.0] - 2026-10-11

### Adicionado
- Tutorial: seis missões com Jaina Proudmore, como no original — Hogger, Millhouse Manavento, Andarilho das Lendas Cho, Rei Mukla, Rosarães Guima, Illidan Tempesfúria.
- Dicas passo a passo, falas dos chefes, regras das primeiras missões (não dá para perder, não dá para encerrar o turno com mana ou ataque não gasto), o poder heroico é liberado na quinta missão.
- Cartas dos chefes do tutorial: Hogger ESMAGA!, Barril, Pisada, Vontade de Mukla, Transcendência, Chamas de Azzinoth, Estouro Flamejante e outras.
- Tela de recompensa após a vitória; o progresso do tutorial é salvo, e as missões concluídas podem ser jogadas de novo.

## [0.4.0] - 2026-10-11

### Adicionado
- Jogo online no navegador sem servidor próprio: WebRTC direto entre navegadores, STUN público do Google. O anfitrião cria um código de convite, o convidado responde com um código de resposta; os códigos podem ser enviados por qualquer mensageiro.
- Sincronização da partida: os dois lados verificam o estado do jogo após cada jogada; em caso de divergência, versão incorreta do jogo ou queda da conexão, aparece uma mensagem clara.
- Nome do jogador (visível ao oponente), 6 emoções e o botão "silenciar oponente".

### Corrigido (após a revisão)
- No jogo online, os dois jogadores escolhem o mulligan ao mesmo tempo.
- Conexão mais confiável entre redes diferentes: o jogo espera o navegador descobrir o endereço externo; há um tempo limite de conexão com dica.
- Mensagens claras: "o oponente saiu", "outra versão do jogo", "dados de cartas diferentes", "dessincronização".
- As emoções não podem ser enviadas mais de uma vez a cada 1,5 segundo; "silenciar" esconde imediatamente a emoção exibida.

## [0.3.0] - 2026-10-11

### Adicionado
- Coleção: todas as 382 cartas, páginas de 8 cartas, abas de classes, filtro de custo, busca, carta ampliada ao passar o cursor.
- Baralhos: quantidade ilimitada, criação, edição, cópia, exclusão; regras do Hearthstone (30 cartas, 2 cópias, 1 lendária, apenas da própria classe e neutras).
- Os baralhos são salvos no navegador e permanecem após reiniciar; um arquivo corrompido não se perde, é movido para `decks.bad.json`.
- Códigos de baralho do Hearthstone: exportação no formato Classic; importação de códigos nos formatos Classic, Standard e Wild, incluindo baralhos antigos de 2014–2016 com as cartas originais e texto copiado do cliente.
- Treino: escolha do próprio baralho; um baralho incompleto não pode ser iniciado.

### Corrigido (após a revisão)
- O erro de importação de código é mostrado na janela de importação.
- Um baralho com uma carta que deixou de existir abre e pode ser editado; o jogador é avisado se o arquivo de baralhos estava corrompido (a cópia é salva).
- São importados códigos de baralho com outros visuais de herói (Magni, Medivh etc.) e códigos de texto com título na primeira linha.
- O baralho é salvo após cada alteração, e não só pelo botão "Done".

## [0.2.0] - 2026-10-11

### Adicionado
- Menu principal, escolha de classe para o treino, baralhos básicos das nove classes.
- Mesa de jogo: heróis, poderes heroicos, armas, segredos, mesas, mãos, mana; mulligan, Escolha Um, escolha de Rastreamento, tela de fim de partida.
- Controle pelo mouse: carta → opção → lugar na mesa → alvo; ataque; poder heroico; dica com carta ampliada.
- Efeitos simples: números flutuantes de dano e cura, sombra do lacaio morto, tremor de tela em dano forte.
- Bot de treino: testa ações em uma cópia do jogo e escolhe a melhor.
- Histórico de turnos durante a partida: todos os turnos desde o início, sem limite de tamanho; as cartas compradas pelo oponente ficam ocultas.
- Mesa de depuração: cenário em JSON, busca de carta e adição à mão, à mesa ou ao baralho; jogo contra o bot ou pelos dois lados; botão "Posição → JSON".

### Corrigido (após a revisão)
- Dá para colocar um lacaio entre outros clicando no lacaio vizinho.
- O histórico não mostra ao oponente as cartas descartadas por Rastreamento.
- A mesa de depuração informa tipos de campo incorretos no cenário e não inicia uma partida quebrada.
- Desistir da partida exige confirmação.
- O bot pensa mais rápido em posições grandes.

### Corrigido
- O segredo conta como feitiço: Moreia de Mana, Arquimago Antônidas, Piromante Selvagem, Leiloeiro de Geringontzan, Professora Violeta e Viciada em Mana o enxergam; Contrafeitiço cancela o segredo.
- Insanidade Sombria: o lacaio roubado pode atacar mesmo que tenha atacado no turno anterior do dono.
- Rastreamento não descarta cartas que o jogador não viu.
- Mulligan: o resultado não depende da ordem em que os jogadores confirmaram a escolha (importante para o jogo online).
- Dá para desistir a qualquer momento, inclusive no turno do oponente e durante o mulligan.
- Os cenários preservam o custo das cartas na mão, o estado do herói e o contador de lacaios jogados; um erro no cenário gera uma mensagem, e não uma falha.
- Cria da Luz não depende da ordem das auras; Ocultar não remove a Furtividade própria do lacaio; Armadilha de Cobra não dispara com a mesa cheia.
- Uma ação inválida (por exemplo, vinda da rede) é rejeitada sem alterar o estado.

## [0.1.0] - 2026-10-11

### Adicionado
- Esqueleto do projeto em Godot 4.7 e executor de testes.
- Dados de 382 cartas colecionáveis do formato Classic (junho de 2014), tokens e cartas do tutorial em 14 idiomas.
- Motor: início da partida, mulligan, A Moeda, turno, mana, Sobrecarga, Fadiga, queima de cartas, descongelamento de Congelado.
- Motor: histórico completo da partida (`history`) — cada ação e todos os seus eventos desde o início da partida.
- Motor: jogar cartas, Grito de Guerra, Combo, Escolha Um, segredos, armas, ataques, Provocação, Furtividade, Fúria dos Ventos, poder heroico, lista de ações legais.
- Motor: cenários — montagem de qualquer posição a partir de JSON e salvamento da posição atual em JSON (base da mesa de depuração).
- Cartas: poderes heroicos das 9 classes, INFERNO!, Aguilhão Mental, Ruptura Mental, A Moeda.
- Cartas: Básicas neutras (43).
- Cartas: Classic COMUNS neutras (40).
- Cartas: Classic RARAS neutras (36).
- Cartas: Classic ÉPICAS neutras (11).
- Cartas: lendárias neutras, de recompensa e promocionais (27) e seus tokens: Bananas, cartas Sonho, Acorde Poderoso, invenções de Gelbin, Totem de Cura.
- Cartas: Druida (25) e variantes de Escolha Um.
- Cartas: Caçador (25), segredos do caçador, Rastreamento.
- Cartas: Mago (25), segredos do mago.
- Cartas: Paladino (25), segredos do paladino.
- Cartas: Sacerdote (25).
- Cartas: Ladino (25), Combo.
- Cartas: Xamã (25), Sobrecarga.
- Cartas: Bruxo (25), Lorde Jaraxxus.
- Cartas: Guerreiro (25). Todas as 382 cartas colecionáveis do formato Classic estão implementadas.
- Verificação de completude: toda carta com efeito tem um gancho; 1000 partidas aleatórias sem erros; o motor funciona na build web, o hash coincide com o nativo.
