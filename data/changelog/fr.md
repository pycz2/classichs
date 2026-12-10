# Journal des modifications

Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/). Versions : [SemVer](https://semver.org/lang/fr/).

## [Unreleased]

## [0.81.0] - 2026-12-10

### Ajouté
- La niche d’un deck vide rougeoie : un magma orange régulier sous une légère brume, un bord clair qui frémit et une douce lumière qui sort de la niche. Le feu s’allume lentement quand la dernière carte est piochée et s’éteint quand une carte revient dans le deck.
- La vitesse des animations dans les paramètres peut maintenant aussi ralentir : 0,75x, 0,5x ou 0,25x.

### Modifié
- Les decks reposent dans leurs niches au bord droit du plateau, en perspective, comme dans l’original, et les cartes ont des coins arrondis.
- Une carte piochée sort de la niche dos vers vous, se redresse au-dessus et ne s’envole qu’ensuite : la vôtre se tourne face vers vous en chemin, celle de l’adversaire vole vers lui face cachée. Une carte qui rentre dans un deck fait la même chose à l’envers, et la carte de fatigue sort elle aussi de la niche vide.
- La mèche du tour est une corde peinte avec une ombre : elle sort de sous « Fin du tour » et brûle vers le bouton, avec une braise rougeoyante, une petite flamme, des étincelles, de la fumée et de la cendre. Quand le feu atteint le bouton, une détonation retentit, le bouton se retourne sur le tour de l’adversaire et le plateau tremble, avec les taches de dégâts, les nombres flottants et les cartes en vol.
- Le blason de classe sous le portrait du héros est posé dans un médaillon rond aux couleurs de la classe.
- « Fin du tour », l’horloge et les decks sont remontés pour que le milieu du bouton soit sur la ligne de la mèche. Les deux barres de mana sont alignées, et le pouvoir héroïque et l’arme de l’adversaire sont un peu plus bas.
- L’infobulle du deck montre les cartes du deck et de la main avec deux petites icônes chiffrées au lieu de mots. Elle apparaît plus vite : 0,2 seconde après que le pointeur arrive sur le deck.
- Les dos de carte « Arcanes », « Or » et « Nuit » sont maintenant peints comme les six autres : une étoile dans un anneau sur fond violet, un soleil sur fond or, un croissant de lune avec des étoiles sur bleu profond.
- Les cristaux de mana en partie sont maintenant des images dans le style des icônes du jeu : des gemmes bleues hexagonales serties de bronze. Plein, dépensé, pas encore gagné, bloqué par la surcharge, temporaire (grâce à la Pièce) et sur le point d’être dépensé par la carte sous le pointeur, chaque état a son propre aspect. Un petit cadenas pend au-dessus des cristaux que la surcharge bloquera au tour suivant, et le nombre de mana à côté ne change pas.
- Les niveaux des bots sont redessinés en bronze : un médaillon de la couleur du niveau avec une, deux, trois ou quatre épées et autant de gemmes en dessous. Les mêmes images ornent les boutons de niveau de la fenêtre « Ajouter des bots » d’un tournoi, avec l’étiquette « Niveau » centrée au-dessus. En Entraînement, le titre « Difficulté du bot » est lui aussi centré au-dessus des boutons de niveau.
- La liste des tournois et l’en-tête d’un tournoi montrent la nouvelle icône de tournoi au lieu de l’ancienne coupe.
- Le curseur du jeu est redessiné dans le même style bronze : une flèche sombre cerclée de bronze, ambre au-dessus des boutons et avec une carte quand vous en tenez une, un viseur de bronze avec un point vert et un signe rouge d’interdiction. La pointe de la flèche et le centre du viseur visent le même endroit qu’avant, et l’interrupteur « Curseur du système » fonctionne comme avant.

### Corrigé
- Les emoji s’affichent partout dans la discussion des tournois et dans les messages privés. Dans la version navigateur, c’étaient de petits carrés : un jeu dans le navigateur n’a pas les polices du système, et la police du jeu n’avait pas d’emoji. Le jeu apporte maintenant sa propre police d’emoji en couleur, et les emoji ont le même aspect dans le navigateur et dans l’application.
- Dans la version navigateur, les emoji du sélecteur du système (Ctrl+Cmd+Espace sur Mac) arrivent maintenant dans la ligne de message. Avant, l’emoji choisi se perdait.

## [0.80.0] - 2026-12-10

### Modifié
- Toutes les icônes de l'interface sont redessinées dans un seul style : bronze ancien gravé, éclairé d'en haut à gauche, beaucoup avec un détail de couleur (émail rouge, bleu ou vert, une gemme ou un sceau de cire). Les boutons du menu, les onglets de mode, les filtres de la collection, les blasons des classes, les étoiles de rang, les boutons de rediffusion et les icônes de tournoi ont les nouvelles images.

## [0.79.0] - 2026-12-10

### Ajouté
- Les codes de deck des sites actuels s’importent maintenant : le jeu reconnaît aussi les anciennes cartes par les numéros de leurs rééditions plus tardives (l’ensemble Core de 2021 et d’autres). Si une carte n’existe pas dans la version du jeu choisie, le message la nomme.
- L’export d’un deck copie avec le code la liste du deck dans la langue du jeu, comme dans l’original : nom du deck, classe, format, version et une ligne par carte. L’import lit ce texte.
- L’entraînement permet de choisir le deck du bot : le deck de base, un deck prêt au hasard de sa classe ou de n’importe quelle classe, ou un deck prêt précis. En Standard, le bot ne prend que des decks Standard, et le choix est retenu.
- Votre dos de carte est maintenant gardé sur le serveur, un par compte ; sans serveur, le jeu garde celui des paramètres de l’appareil. En partie, l’adversaire et les spectateurs voient vos cartes avec votre dos, et celles de l’adversaire avec le sien. Les paramètres montrent le dos de carte en image, avec son nom au survol, et un clic ouvre une fenêtre avec tous les dos de cette version.
- Un deck peut avoir son propre dos de carte et son propre portrait de héros, réglés par le bouton à côté du nom du deck. Les portraits (Medivh, Magni et d’autres) se choisissent par classe quand le jeu a leurs images. Un deck sans réglage prend vos choix habituels.
- Le jeu a son propre curseur, une flèche sombre cerclée d’or. Il devient ambre au-dessus d’un bouton ou d’une carte en main, un anneau doré quand vous choisissez une cible et un cercle rouge barré au-dessus de ce qui ne peut pas être ciblé. L’interrupteur « Curseur du système » des paramètres ramène le curseur habituel.
- Chaque coup affiche une tache avec le nombre sur le serviteur ou le héros blessé. Tous les coups d’une même étape s’affichent ensemble, un coup sur un Bouclier divin montre 0, et un héros avec de l’armure montre un seul nombre pour tout le coup. Les soins s’affichent en éclat vert avec « +N ».
- La musique d’un légendaire joue aussi quand il sort du deck (Neunœil le pirate après un pirate, les serviteurs avec Appel). Les copies et les jetons ne la jouent pas.
- Un paquet de médias peut différer selon la version du jeu, et chaque version sonne comme à son époque : l’ancienne réplique de Neunœil le pirate avant son affaiblissement, Maîtresse de Douleur et la Succube avant la refonte de 2019, les anciennes et nouvelles répliques de Chroniqueur Cho et de Gardienne des secrets. Les rangs débutants 50–26, les rangs 25–1 et Légende montrent leurs vraies médailles quand le paquet de médias les a.

### Modifié
- Les decks se tiennent au bord droit du plateau, dans des niches du cadre, comme dans l’original : celui de l’adversaire au-dessus de « Fin du tour », le vôtre en dessous. La carte se voit en entier, dos vers vous, avec à droite une bande d’épaisseur qui s’amincit au fil des pioches.
- Un serviteur avec Cri de guerre que vous posez puis dirigez vers une cible reste à sa place dès le début, et son Cri de guerre part de là. Avant, il revenait vers la main pendant le Cri de guerre.
- Sur téléphone, les decks de « Mes decks » n’ont plus de petits boutons. Toucher un deck ouvre en dessous de grands boutons « Modifier », « Copier », « Exporter le code » et « Supprimer ».
- Le bot n’abandonne plus quand il voit qu’il perdra au tour suivant. Il joue son tour jusqu’au bout avec des Provocations, des soins, de l’armure, l’élimination des menaces et ses propres attaques, et choisit la ligne qui tient le plus longtemps. Tous les niveaux jouent ainsi.
- En partie en réseau, les deux joueurs voient le même plateau, tout comme les spectateurs et le replay de la partie.
- Les parties amicales se jouent à l’intérieur des versions du jeu : si votre ami est dans une autre version, le jeu propose d’y passer. Celui qui invite choisit le mode (Standard ou Libre), et les decks sont choisis pour ce mode.
- Les icônes sont nettes sur tout écran : Retina, grande fenêtre, 4K et navigateur. Avant, elles étaient étirées et floues.
- Le jeu ajuste le nom, le texte et la race de chaque carte à la taille qu’elle a à l’écran : en main, dans la Collection, en grand. Les lettres sont plus grandes dans toutes les langues, les lignes ont à peu près la même longueur, et le texte ne déborde plus sur les gemmes.
- L’image d’une carte se cadre maintenant séparément pour l’historique des parties, les listes de deck, l’image ronde d’un joueur et le Classement. Le choix de fenêtre du Studio contient ces fenêtres.

### Corrigé
- Un effet inflige maintenant tous ses dégâts avant que quoi que ce soit meure. Dans les versions du jeu d’avant juin 2015, Balayage tuait un Golem des moissons puis frappait le Golem endommagé qu’il laissait ; maintenant ce golem survit. Tir explosif dans ces versions, Furtif sombrefer et Destruction élémentaire fonctionnent de la même façon.
- Avec Forgecristal Kangor sur le plateau, le texte des sorts et du pouvoir héroïque montre les soins doublés.
- Les ombres des serviteurs, des héros, du pouvoir héroïque et de l’arme sont plus proches d’eux, et l’attaque d’une carte ne se décale plus de l’épée derrière elle quand la carte s’incline. Les bords des infobulles des mots-clés ne sont plus coupés. Les cartes lancées à la pioche et les cartes mises en main depuis le deck sans pioche baissent le compte du deck à leur propre moment.
- Les portraits des héros dans la liste des decks ne disparaissent plus après un long feuilletage de la Collection.
- Les tournois d’une version autre que celle par défaut voient maintenant les decks de cette version au lieu d’afficher « aucun deck ». Les parties de bots des tournois se partagent les places équitablement : un petit tournoi n’attend plus qu’un grand prenne toutes les places.
- Envoyer un signalement de problème avec un message vocal ne fige plus le jeu : l’enregistrement se prépare en arrière-plan, avec une barre de progression pendant la préparation et l’envoi. La version web enregistre de nouveau le message vocal.

## [0.78.1] - 2026-12-03

### Ajouté
- La recherche de la Collection et de l’éditeur de deck trouve aussi les cartes par race et par mot-clé. Par exemple, « murloc » montre tous les murlocs et « provocation » toutes les cartes avec Provocation. Les noms marchent dans la langue du jeu et en anglais, sans tenir compte des majuscules ni des accents, et un bout de mot suffit (« murl », « deathr »).
- Dans l’Arène, une carte de la liste du deck s’affiche en grand avec ses aides : survolez-la, ou sur téléphone gardez le doigt dessus. Cela marche dans l’Arène locale et sur un serveur.
- Bouclier divin devient un doux dôme doré au-dessus du serviteur ; quand un coup retire le bouclier, le dôme s’illumine et se brise. Insensible entoure un serviteur ou un héros d’un anneau bleu argenté orné de runes. Un serviteur blessé avec Accès de rage rougeoie de l’intérieur, un serviteur avec une aura répand des ondes de lumière sur la table, un serviteur endormi est pris dans de l’ambre sombre, et un héros en Forme d’Ombre est voilé d’une fumée violette.
- Toxicité et Exaltation ont leurs propres marques. Un Râle d’agonie donné par un sort (Esprit ancestral, Âme de la forêt) montre lui aussi le crâne.
- La copie d’une carte Écho dans la main est pâle et translucide, comme un fantôme. Tant que vous tenez une carte avec Sort double, une copie translucide reste à sa place dans la main, et la vraie copie arrive exactement là.
- En survolant la Quête d’un héros, les deux joueurs voient sa progression, et pour la Quête du voleur les cartes jouées le plus souvent.
- Un tournoi peut avoir deux bannissements, et chacun apporte alors deux decks de plus. Le dé à côté du nom d’un tournoi invente un nom de trois mots anglais au hasard, et l’heure de début avance aussi d’une minute.

### Modifié
- Un deck Libre est entouré de lierre peint, avec des grappes de feuilles aux coins et une ombre douce. Les lignes de deck, l’en-tête de l’éditeur, les modèles et les decks sur un serveur et en tournoi ont tous ce cadre. Sur un serveur, tant que Standard est choisi, les decks Libres restent visibles mais grisés, et l’info-bulle dit pourquoi.
- Les cartes ont un peu plus de relief : un grain de papier à peine visible sous le texte, un léger tissage sur le fond coloré, le nom sur un ruban déroulé comme un parchemin, et des cadres plus fins et biseautés autour de l’image et de la carte. Les textes et les nombres se lisent comme avant, et une partie avec des cartes en main tourne même un peu plus vite.
- Toutes les icônes de l’interface ont du relief et une ombre douce. Les étoiles de rang sont en relief, et une étoile vide ressemble à une alvéole creusée. Les modes de jeu (Jouer et Arène, Partie libre et Classé, Standard et Libre) se choisissent par des icônes avec info-bulle, la choisie cerclée d’or.
- Les cartes qui se transforment chaque tour dans la main ne tremblent plus et se balancent lentement sous un léger reflet irisé. Avec « Effets réduits », tous les nouveaux effets de la table sont dessinés sans animation.
- Le texte des sorts et du pouvoir héroïque montre les dégâts et les soins tels qu’ils seront vraiment, avec Dégâts des sorts et Prophète Velen, entre astérisques comme dans l’original.
- Un serviteur à qui vous ordonnez d’attaquer, la carte jouée et le pouvoir héroïque cessent de briller tout de suite, en partie sur serveur aussi. Un serviteur avec Ruée qui ne peut attaquer que des serviteurs ce tour-ci brille d’un vert un peu plus clair.
- Le deck se tient droit dans sa fente et s’amincit à chaque carte piochée. Les bulles des cartes ne nomment plus l’extension.

### Corrigé
- Vol de vie et Flammes sacrées soignent au moment même où ils infligent les dégâts. Changeforme, Griffe et Morsure donnent l’attaque et l’armure en même temps, et l’attaque du héros n’apparaît plus avant l’effet.
- Un personnage gelé pendant son propre tour alors qu’il ne pouvait plus attaquer reste gelé pendant tout son tour suivant.
- Le bouton de format de l’éditeur de deck montre le format du deck. Les icônes du haut du menu de jeu sur serveur ne chevauchent plus la ligne en dessous, et si une version n’a pas WebRTC, la raison est écrite sous « Partie par code ».

## [0.78.0] - 2026-12-03

### Ajouté
- Un nouveau menu du jeu, plus court et le même dans chaque version : « Jouer » (Solo : entraînement et tutoriel ; Multijoueur : sur un serveur, partie par code, tournois), « Collection », « Classement », « Replays », « Paramètres », « Quitter le jeu ». Les menus, les modes, les serveurs, les amis et les filtres partagent un même jeu d’icônes dessinées, chacune avec une infobulle dans la langue du jeu.
- Chaque version du jeu a maintenant le tutoriel, avec les mêmes cartes que dans Classique. Partout où vous choisissez un deck, y compris pour un tournoi ou une partie amicale, un bouton « Collection » permet de construire ou d’importer un deck puis de revenir. L’invitation d’un ami attend tant que vous êtes dans la collection.
- Un deck se crée désormais en Standard ou en Libre et garde son format. Un deck Libre a un cadre de lianes et ne peut pas être choisi dans une partie Standard. Un deck Standard passe en Libre d’un seul bouton, et ne redevient Standard que si aucune de ses cartes n’est Libre.
- Écran des versions du jeu : une étoile marque vos versions favorites, chaque extension a son propre fond, et une frise en haut montre toutes les versions. Choisissez deux versions et appuyez sur « Voir les différences », ou parcourez les paires voisines dans « Historique des changements ». Les filtres des changements sont des cases à cocher, avec un choix tout prêt « Changements de jeu uniquement ».
- Chaque version du jeu a sa propre Arène : une course dans une version n’empêche plus de commencer l’Arène dans une autre. Le choix des cartes montre les mêmes infobulles qu’en partie, et la carte choisie vole dans la liste du deck.
- Les tournois appartiennent à une version du jeu, et chacun a un mode : Standard, Libre ou Arène. Dans un tournoi d’Arène, personne n’apporte de deck : joueurs et bots composent les leurs selon les règles de l’Arène avant le premier tour. On peut ajouter des bots de n’importe quel niveau tant qu’il reste des places.
- Chaque joueur a une image, l’un des 20 héros légendaires de Classique (Leeroy, Ragnaros, Ysera et d’autres). Elle apparaît partout où un joueur est montré, et se change dans le panneau des amis. Dans une partie classée, le rang des deux joueurs s’affiche à côté de leur nom.
- Sous votre pseudo s’affichent l’emblème de votre rang, son numéro et de vraies étoiles, pleines et vides. Après une partie classée, un grand écran montre l’étoile gagnée ou perdue, ou votre rang qui monte ou descend. Pendant la recherche d’un adversaire, un portail doré tourne autour de votre héros et des noms drôles inventés défilent, jusqu’à ce que le rouleau s’arrête sur le nom de votre adversaire.
- La liste d’amis montre qui est en ligne et quand les autres l’ont été pour la dernière fois. Vous pouvez aussi écrire à un ami hors ligne, il lira le message à sa prochaine connexion.
- Nouveaux dos de carte : six communs (Âtre, Runes, Dragon, Bosquet, Forge, Marée) et un pour chaque extension, chacun avec un grand emblème en relief sur un fond calme. Dans les paramètres, pointez un dos de carte pour le voir en grand (sur téléphone, gardez le doigt dessus).
- Le plateau d’une partie est tiré au hasard parmi ceux de l’époque de la version et de toutes les époques précédentes. La musique aussi, sans jamais jouer deux fois de suite le même morceau.
- L’image d’une carte peut être cadrée à part pour sa ligne dans une liste de deck, et l’image d’un héros pour son portrait. Le Studio a un choix de fenêtre pour cela.

### Modifié
- Le classement est refait, avec les onglets « Classé » et « Arène », et « Standard » et « Libre » sous « Classé ». Il n’y a plus de « Top 100 Légende » à part : les joueurs Légende sont en tête de la liste, et un trait marque où finit la Légende.
- Dans la collection, les flèches de page sont à gauche et à droite des cartes, et les pages continuent de classe en classe jusqu’aux cartes neutres. Le type, la rareté et l’extension se choisissent dans des listes où l’on peut en cocher plusieurs.
- L’écran du tournoi est refait : des icônes sur les onglets, les boutons et les règles, la discussion à droite de l’« Aperçu », et un compte à rebours jusqu’à chaque étape. Le panneau d’administration règle combien de parties de bots tournent en même temps dans les tournois.
- Les boutons « Amis » et « Signaler un problème » sont ensemble dans le coin inférieur gauche de chaque écran, et en partie votre nom est au-dessus. Les boutons de l’écran des serveurs, du salon et du panneau des amis sont maintenant des icônes.
- Le journal des modifications s’ouvre sur les 10 versions les plus récentes, et les boutons du bas mènent aux plus anciennes. Dans le panneau d’administration, le numéro de version dans le coin l’ouvre.
- L’interface a du relief. Les boutons et les panneaux sont éclairés par le haut, les cartes, les serviteurs et le deck projettent des ombres douces, une lampe chaude est suspendue au-dessus du plateau, et une carte sous le curseur pivote un peu et accroche un reflet. Sur les appareils modestes, « Effets réduits » dans les paramètres coupe tout cela.
- Le deck se tient sur la tranche dans une fente de la table et s’amincit à chaque pioche, et la carte piochée sort de la fente. Une carte mélangée dans un deck y vole depuis sa place, et les cartes détruites dans un deck en sortent et brûlent. Le suivi de deck montre les cartes mélangées que vous connaissez, avec une section pour le deck de l’adversaire.
- Une carte modifiée dans votre main grossit un peu au lieu de laisser une traînée verte, les cartes qui se transforment à chaque tour scintillent, et les pierres de sort montrent où en est leur amélioration. Un serviteur qui invoque plusieurs serviteurs les place des deux côtés de lui. Les spectateurs voient les deux mains à leur place dans la partie.

### Corrigé
- La marque de Toxicité s’affiche de nouveau sur les serviteurs. « Fin du tour » ne se retourne qu’une fois quand l’adversaire finit son tour, et les marques de Secret et de quête restent par-dessus un nouveau héros.
- La musique ne s’arrête plus après une victoire ou une défaite, dans le salon ou dans les tournois. L’interrupteur Standard/Libre de l’entraînement reste à l’écran, les boutons de l’Arène en partie par code ne cachent plus le coin des amis, et les éclats d’un héros brisé montrent le portrait tel qu’il était sur la table.

## [0.77.1] - 2026-12-01

### Corrigé
- Dans le navigateur, les jeux et les paquets de médias se téléchargent de nouveau depuis un serveur. Avant, le téléchargement allait au bout mais le paquet ne s’installait pas : « Ce n’est pas un paquet de jeu » et « Le téléchargement est endommagé ».
- Un serveur que vous venez d’ajouter s’ouvre tout de suite : « Ouvrir » mène à sa connexion. Avant, « Ouvrir » ne faisait rien tant qu’on ne quittait pas la liste des serveurs pour y revenir.
- Dans le panneau d’administration, les images et les sons d’un jeu sont placés sous ce jeu, en retrait. Si le serveur n’a pas le jeu, le paquet est listé à part en bas, avec un avertissement.
- Le serveur refuse des images et des sons tant qu’il n’a pas leur jeu, et le dit clairement. On ne peut pas supprimer un jeu tant que des images et des sons pour lui sont sur le serveur : le panneau les nomme, il faut les supprimer d’abord.

## [0.77.0] - 2026-11-30

### Ajouté
- Le serveur a désormais un classement public pour chaque version du jeu : le bouton « Classement » dans le menu de la version ou dans le salon. L’onglet « Classé » montre les places, les rangs et les étoiles, les numéros de Légende et une liste à part « Top 100 Légende ». L’onglet « Arène » montre la moyenne de victoires, la meilleure course, les courses à 12 victoires et le nombre de courses. Votre place est en haut, votre ligne est surlignée, la liste avance par 50.
- Vous seul voyez désormais le nom de votre compte. Dans les amis, les discussions, les parties, les tournois, les replays et le classement, les autres joueurs voient votre pseudo. Le serveur vous en donne un, et vous pouvez le changer dans le panneau des amis.
- Les images, sons et musiques d’un jeu peuvent maintenant venir en paquets de médias séparés. Classique est le jeu lui-même (les règles de chaque version, nos sons et musiques) plus le paquet de médias « Classique : images et musique » (les illustrations des cartes, les fonds et plateaux de chaque extension, la musique libre). Les deux sont fournis avec le jeu.
- Un paquet de médias s’installe depuis un fichier ou un serveur. Ses images, sons et musiques s’ajoutent au choix du jeu dans la bibliothèque et dans la liste des jeux d’un serveur. Supprimez-le et son apparence disparaît. Sans paquet de médias, le jeu dessine lui-même ses cartes. Un serveur reçoit et distribue les paquets de médias comme les jeux, et montre chacun sous son jeu.

### Modifié
- Les gros jeux (Classique avec toutes ses versions) ne figent plus le navigateur : à la première entrée dans Classique, la page restait bloquée environ 37 secondes. Le choix de la version, les decks, les modèles d’un nouveau deck et la première vérification d’un deck s’ouvrent maintenant en une fraction de seconde au lieu de 2 à 6 secondes.
- Sur ordinateur et Android, un jeu installé est décompressé une fois en arrière-plan (l’étape « Décompression » dans la fenêtre d’installation, visible sur chaque écran) puis lu depuis son dossier. Le fichier du jeu reste. Les jeux installés avant se décompressent d’eux-mêmes au premier lancement du nouveau client. Un serveur décompresse aussi chaque jeu une fois à côté de son stockage ; on télécharge toujours le fichier du jeu.
- « Signaler un problème » est maintenant une icône à côté du bouton Amis. Elle est sur chaque écran (menus, partie, observation d’un ami, replays), et le bouton Amis ne la cache plus. Le nombre de réponses non lues s’affiche directement sur l’icône.

## [0.76.0] - 2026-11-28

### Modifié
- Le jeu a désormais deux jeux : Classique (toutes les versions de 2014 à 2019 dans un seul paquet) et Neon. Les paquets séparés (Classique 2014, Naxxramas et les extensions) disparaissent du jeu et du serveur ; leurs anciennes parties et decks restent dans la base du serveur.
- Classique s’ouvre sur l’écran « Versions » : les versions par époque, chacune avec sa date et ce qui a changé. « Jouer à cette version » l’ouvre comme un jeu à part, avec son menu, ses modes, son Arène, son classement et ses decks ; impossible de passer à une autre version de l’intérieur — « Quitter la partie » ramène à la liste. « Comparer les versions » s’y trouve aussi, en local et sur un serveur.
- Chaque version a l’allure de son extension : le menu, la collection, le plateau et les écrans de victoire, de défaite et d’égalité. Chaque image, son et police est stocké une seule fois dans le paquet.
- Les decks sont propres à chaque version ; vos anciens decks Classique (sur l’appareil et sur le serveur) sont copiés une fois dans la version de mai 2014. Un tournoi se crée dans une version et un mode. Un joueur peut garder jusqu’à 1000 decks sur un serveur au lieu de 100.

## [0.75.0] - 2026-11-26

### Ajouté
- ClassicHS Studio, un éditeur de cartes : une application à part pour l’ordinateur et le navigateur. Commencer son propre jeu ou ouvrir une copie d’un paquet installé : noms en 8 langues, règles, images, musique et sons du jeu, classes avec héros et pouvoirs héroïques, extensions, raretés, types et decks prêts. Un jeu se vérifie avec des bots, s’enregistre en .cardpack, s’installe dans le jeu, s’envoie sur un serveur et s’essaie en partie contre le bot. Les changements s’enregistrent seuls.
- Les cartes dans le Studio : un formulaire avec les valeurs, le type, la rareté, la classe (ou plusieurs), l’extension et les mots-clés, le nom et le texte en 8 langues avec surlignage, l’illustration avec cadrage, ses sons et répliques ; la carte et le serviteur sur le plateau s’affichent aussitôt, comme le jeu les dessine.
- Des effets faits de blocs « quand, sur qui, quoi faire » : Cri de guerre, Râle d’agonie, Combo, Secrets, auras, début et fin du tour, attaque et dégâts, 19 actions (dégâts, soins, pioche, invocation, améliorations, Gel, Transformation, Découverte, etc.). Le Studio écrit le script Lua et propose le texte de la carte ; le script se modifie à la main.

## [0.74.0] - 2026-11-26

### Ajouté
- Sous-serveurs : un serveur porte de nombreux serveurs de jeu, chacun à son adresse `/s/<nom>` avec ses joueurs, jeux, classements, tournois, discussions, replays et réglages. Un seul compte sert sur tous les sous-serveurs. Une invitation d’administrateur crée un nouveau sous-serveur ; le super-administrateur fixe le quota de sous-serveurs et les limites (joueurs, paquets, stockage), l’administrateur d’un sous-serveur peut seulement les baisser. La page « Serveurs » du super-administrateur : liste, suspension, disponibilité, accès au panneau de tout sous-serveur, suppression. Une bibliothèque de jeux commune à tous les sous-serveurs plus les jeux propres de chacun.
- Rôles et permissions au lieu de « admin ou non » : super-administrateur, administrateur, modérateur, observateur et vos propres rôles faits de permissions. Chaque action d’administration vérifie sa permission, la page « Rôles » les attribue, le journal montre qui a changé quoi et quand.
- Signalements de problèmes depuis le jeu : un bouton avec le nombre de réponses non lues, une capture d’écran (jusqu’à 10 Mo) et un message vocal (jusqu’à 1 minute), envoyés à la connexion suivante hors ligne. « Mes signalements » est le fil avec l’administrateur, ouvert ou fermé. Le panneau a la liste avec les non-lus, le fil avec images et voix, Résolu, Rejeté, fusion des doublons, suppression et purge des anciens, export d’un ou de plusieurs en zip ou JSON et « Copier pour un agent ».
- Discussions de tournoi : une discussion commune dans la liste des tournois et une par tournoi, marques « admin » et « créateur », un message supprimé par un modérateur reste comme « supprimé par … », la discussion d’un tournoi se ferme 10 minutes après sa fin. Le panneau montre les discussions et y écrit. Discussions et messages privés sont gardés 2 semaines ; le super-administrateur fixe la durée (ou illimitée).

### Modifié
- L’adresse d’un serveur dans le jeu peut avoir un chemin (`https://serveur/s/nom`).
- L’entraînement retient Standard ou Libre ; les replays gardent le format ; « Comparer les versions » ne compte plus le balisage du texte comme un changement.
- Le serveur compte la mémoire des jeux de règles (448 Mo) au lieu de leur nombre.

### Corrigé
- Bénédiction de sagesse pioche une carte par bénédiction, pas deux. Force de la nature ne se joue pas sur un plateau plein. Deuillegivre ramène le serviteur de son dernier coup. C’Thun ramené par Rédemption ou Résurrection reçoit toutes les améliorations des cultistes.

## [0.73.0] - 2026-11-26

### Ajouté
- Un nouveau jeu, « Hearthstone 2014–2019 : toutes les versions » : un paquet avec les 58 versions du jeu, du lancement en mars 2014 à juillet 2019. Chaque version a ses cartes, pouvoirs héroïques et jetons, les textes de ce patch en 8 langues et ses règles : Lâcher les chiens à 2 au lancement, les nerfs de Leeroy Jenkins, du Commandant chanteguerre, de Yogg-Saron et d’Innervation, l’ancien ordre des dégâts de Balayage, les chefs murlocs avant et après 6.2, Marin le Renard et SN1P-SN4P donnés avant leurs extensions, et bien plus.
- Le choix de version dans la bibliothèque : versions groupées par époque, chacune avec sa date et ce qui a changé. « Comparer les versions » montre toute carte qui diffère entre deux versions : à gauche comme dans la première, à droite comme dans la seconde, les changements entourés en rouge ; puis les cartes ajoutées et retirées, avec des filtres par classe, changement et nom.
- Standard et Libre à partir des Murmures des Dieux très anciens : les extensions de chaque format à leur époque, une partie Standard ne crée que des cartes aléatoires Standard, les decks Libres sont marqués, l’éditeur de decks filtre par format. L’Arène de chaque version propose les cartes et interdictions de son époque. Chaque version a ses decks de HearthPwn — 2370 en tout.
- Parties sur le serveur : l’écran « Jouer » choisit la version et le mode. Chaque version et chaque mode a son classement et ses adversaires.
- Les outils de débogage connaissent toutes les mécaniques : l’éditeur de scène prend les cartes de héros, tout pouvoir héroïque, les quêtes, les mots-clés et marqueurs avec un nombre, les améliorations et le Râle d’agonie d’une autre carte sur n’importe quelle carte. Chaque carte a des scénarios — génériques et plus de six cents interactions délicates de toutes les extensions — avec les marques réussi / échoué et un parcours du jeu entier carte par carte ; les marques s’exportent en JSON.
- L’illustration d’une carte peut être déplacée et agrandie dans sa fenêtre : art/<ensemble>/framing.json d’un ensemble d’images, suivi partout où l’image apparaît.
- Le mode classé de chaque version suit les règles de son époque : étoiles par rang, bonus de série de victoires, paliers de rang, réinitialisation de saison (dès 2018 : 4 rangs sous le meilleur, jamais sous 20 une fois le rang 15 atteint), rangs des nouveaux joueurs 50–26 dès octobre 2018 ; les noms des rangs tels que le jeu les avait. L’Arène va toujours jusqu’à 12 victoires ou 3 défaites. L’Arène de leurs versions reçoit les 28 cartes des Tavernes du temps et 9 cartes BlizzCon, et dès le patch 14.2 Zayle, Cape d’ombre, avec ses cinq decks.

### Modifié
- Un jeu venu d’un serveur, d’un fichier ou de l’adversaire par code s’installe en arrière-plan et ne bloque plus à 99 % : vérifier un paquet de 60 Mo prend une fraction de seconde au lieu de 7 à 19 secondes. Pendant ce temps, on peut quitter l’écran ou jouer une partie ; un petit encadré sur chaque écran montre l’étape. L’envoi de son propre jeu à un serveur, et le panneau d’administration, montrent les étapes du serveur.
- Téléphones et téléphones pliables : chaque écran est visible en entier à toute taille et après chaque pliage, dépliage ou rotation ; les menus ne défilent plus comme une page web.
- Tant que la table montre encore le tour de l’adversaire, votre côté ne trahit rien : aucune carte en surbrillance, le bouton indique toujours « Tour de l’adversaire » ; tout s’allume d’un coup après les animations.

### Corrigé
- Historique de partie : un serviteur Magnétique qui fusionne a une vraie ligne (« … fusionne avec … ») au lieu du mot brut « fuse ».
- Texte des cartes sans mise en page écrite : une ligne faite seulement de mots-clés garde sa propre ligne, comme dans le jeu (Zilliax ne met plus « Magnétisme » sur la même ligne que « Bouclier divin »).
- Les jeux séparés reçoivent les corrections trouvées en bâtissant les versions : le Canon de navire tire après le Cri de guerre du pirate, l’Ombre du néant ne se détruit plus, Mot de pouvoir : Gloire soigne son lanceur, la Jeune pousse est une carte de druide, le Mandebrume améliore aussi le deck, Tir à distance voit le Mouton de la Potion de métamorphose, et les Ténèbres ne comptent plus pour les Géants de la jungle.

## [0.72.2] - 2026-11-20

### Modifié
- Les nouvelles versions sortent plus vite : la compilation sur GitHub réutilise de nouveau son cache des bibliothèques Rust, les tests du jeu tournent pendant les compilations macOS et Windows, l’étiquette de version ne recompile plus le jeu une seconde fois, et le serveur télécharge sa mise à jour directement depuis GitHub.

## [0.72.1] - 2026-11-20

### Ajouté
- Administration du serveur, Jeux : on peut cocher des paquets (un par un, une liste entière ou tous) et les supprimer ensemble. La confirmation énumère ce qui sera supprimé ; un paquet qui n'a pas pu l'être reste coché et le message dit pourquoi.

### Corrigé
- Supercollisionneur : après le coup du héros, le serviteur attaque un voisin, avec des dégâts dans les deux sens. Avant, cette attaque n’avait jamais lieu. Hystérie collective fait maintenant une vraie attaque aussi contre les serviteurs alliés, donc les effets d’attaque et les secrets se déclenchent.

## [0.72.0] - 2026-11-19

### Ajouté
- Les Jeux de Rastakhan 2018 (4 décembre 2018) : Brutalité pour les dégâts excédentaires pendant votre tour, un loa et un esprit pour chaque classe, Zul'jin qui relance chaque sort joué, le Sang vicié d'Hakkar dans les deux decks ; les quatre nouvelles cartes classiques de novembre 2018.
- Projet Armageboum 2018 (7 août 2018) : serviteurs avec Magnétisme qui fusionnent avec les Méca, cartes Oméga pour 10 cristaux de mana, Projets pour les deux joueurs, le Dr Boum avec un nouveau pouvoir héroïque à chaque tour, les decks de Mystifix, des bombes dans le deck adverse.
- L'Essor des Ombres 2019 (9 avril 2019) : les sorts doubles reviennent une fois de plus dans la main, les Plans grandissent à chaque tour en main, des Laquais aux petits Cris de guerre, les méchants de la Ligue du M.A.L. : Rafaam change votre main et votre deck en serviteurs légendaires, Hagatha construit une Horreur à partir de deux sorts, Lazul révèle des cartes de la main adverse.
- La table montre où un effet porte. Quand des cartes en main sont améliorées, une bande de lumière passe sur la main et des flèches montent au-dessus des cartes. Un effet sur un deck le fait enfler et un anneau s'allume au-dessus. Un pouvoir héroïque nouveau ou moins cher s'illumine à sa place.
- Une carte mélangée dans un deck (le vôtre ou celui de l'adversaire) vole jusqu'à ce deck depuis ce qui l'y envoie : le sort joué, un serviteur, un héros, une main ou l'autre deck. Une carte ajoutée à une main vole aussi depuis sa source : Larcin prend des cartes au héros adverse, une carte créée par un serviteur sort du serviteur. Une carte que vous ne devez pas voir vole face cachée.
- Joute : une carte sort de chaque deck, chacune avec le nom de son propriétaire et son coût en grand à côté. La carte gagnante s'illumine, la perdante s'assombrit, puis les deux retournent dans leurs decks.
- Les effets de début de partie se voient sur la table. La carte de Baku la Gobe-lune ou de Genn Grisetête vole dans le pouvoir héroïque, qui s'illumine, nouveau ou moins cher. Cinq serviteurs légendaires volent de la carte du Prince Malchezaar dans le deck, et l'historique a une ligne pour lui.
- Un sort à cible, pendant que vous visez, devient un tourbillon de lumière de son élément au départ de la flèche. Ramené vers la main, il redevient une carte. L'adversaire ne voit toujours que la flèche partant du dos de la carte.
- Un Secret qui se déclenche s'affiche en grand juste au-dessus de sa place : son dos grandit et se retourne en carte, avec le son de révélation propre au Secret.
- Le bouton Fin de tour se retourne sur son autre face quand le tour passe à l'adversaire et inversement.
- L'historique a des lignes pour les cartes cachées améliorées : « 3 cartes du deck de l'adversaire reçoivent +1/+1 ».
- Sur un téléphone tenu à la verticale, le jeu demande de le tourner. À l'horizontale, tous les écrans sauf la partie occupent toute la largeur, le texte y est plus grand, et ce qui ne tient pas en hauteur défile du doigt.

### Modifié
- Les icônes d'attaque, de vie, d'armure et de durabilité sont dans les coins de la carte et dépassent un peu de son bord, l'épée de l'attaque pointe vers l'extérieur. Le texte gagne environ un cinquième de place. Les textes des cartes sont ajustés à nouveau : plus grands là où ils tiennent, coupés aux mots, avec des lignes plus serrées si rien d'autre ne suffit. Aucun texte d'aucun jeu ne sort plus de son cadre ni ne passe sous les icônes, en main, au remplacement des cartes ou sur la grande carte. La gemme de rareté ne cache plus le nom, et le nombre d'exemplaires dans l'éditeur de deck est posé sur une plaque sombre.
- La grande carte ne montre que ses propres cartes liées : pour un objet non identifié, ses quatre versions. Au-delà de six, elles tournent lentement comme une roue vue de côté. Les cartes à trois classes portent une marque avec leurs classes en haut à droite au lieu d'une ligne sous la carte. La copie d'Écho est entourée d'une flamme grise au lieu d'être assombrie, et son texte se lit comme celui de n'importe quelle carte. Un pouvoir héroïque passif, comme celui d'Hagatha, n'affiche plus de coût.
- Les chiffres des cartes en main sont colorés comme sur le plateau : Attaque et Vie au-dessus de ceux imprimés en vert, en dessous en rouge, et ils clignotent quand ils changent. Le coût d'un pouvoir héroïque est vert quand il baisse et rouge quand il augmente. L'Attaque d'une arme en dessous de celle imprimée est maintenant rouge.
- Les dégâts et le gel arrivent au même moment : Éclair de givre, Cône de froid, Blizzard et le coup d'un Élémentaire d’eau frappent et gèlent d'un coup.
- Un nouveau gel : des cristaux de glace s'étendent sur le portrait depuis le bord, du givre borde le contour, des reflets courent sur la glace. Quand un serviteur ou un héros dégèle, la glace fond.
- L'entraînement se fait en trois étapes : le deck, l'adversaire, puis la difficulté du bot en liste du plus facile au plus difficile, chaque niveau avec une image de sa force. Un nouveau deck commence par le choix du héros d'après les portraits, dans une grille de trois sur trois. La fenêtre du match de tournoi se replie en un bouton en haut de l'écran et s'y rouvre. Elle ne cache plus la partie, ni le mulligan ni le résultat.
- Le Sélénien de la jungle est de nouveau une Bête dans les jeux de La Ligue des explorateurs au Bois Maudit, comme dans Hearthstone jusqu’au patch 11.4 (2018). Il n’avait pas de type, et les cartes qui cherchent des Bêtes ne le comptaient pas.

### Corrigé
- Une partie sur le serveur (classée, normale, Arène, contre un bot) ne se fige plus après un choix qui ne change rien de visible. C’était le cas de l’Adaptation du Pterreurdactyle vicieux après son attaque : en choisissant Provocation, Furie des vents ou Bouclier divin, le joueur ne pouvait plus rien faire jusqu’à ce que le minuteur termine le tour.
- Sur l’écran « Jeux », le panneau de droite avec la description du jeu défile, et les boutons « Jouer à ce jeu » et « Supprimer » restent en dessous, toujours visibles. Avec une longue description, ils passaient sous le bord de la fenêtre, sur téléphone aussi.
- La musique d’un serviteur légendaire joué suit maintenant le volume des effets sonores et non celui de la musique. Musique baissée, on l’entendait à peine sous les sons de la carte ; musique coupée, elle ne jouait pas du tout.
- La musique d'un serviteur légendaire se fait de nouveau entendre quand il est joué dans un jeu doté de ses propres sons originaux. Tant qu'aucun jeu de sons n'était choisi à la main, c'était le jeu généré : on entendait les répliques des cartes, mais ni la musique des légendaires ni les sons propres des cartes. Désormais le jeu de sons original d'un jeu est joué tant que vous n'en choisissez pas un autre.
- Les écrans hors partie sont plus soignés. Dans la bibliothèque des jeux, chaque jeu a sa propre tuile illustrée avec son nom, et dessous le nom complet avec l'année et la taille du fichier dans la langue de l'interface ; une erreur après l'ajout d'un fichier s'affiche en entier. Les messages passent à la ligne, se ferment d'une croix et s'affichent aussi sans connexion à un serveur. Le panneau des amis, le chat et les fenêtres du serveur ne laissent plus voir l'écran derrière eux, et un tag enregistré apparaît tout de suite dans le panneau. Les erreurs de connexion, les résultats de la vérification d'un pack et une adresse de serveur incorrecte sont expliqués dans la langue de l'interface. Dans les rediffusions, les noms longs finissent par des points de suspension, et « Regarder » est désactivé pour un jeu absent de l'appareil, son info-bulle disant ce qui manque.
- Les titres des jeux sont maintenant en Alegreya SC. Dans l'ancienne police un 1 ressemblait à un I et « OO » se fondait en anneaux ; la nouvelle a le cyrillique, les titres russes ressemblent donc aux anglais.
- Dans le navigateur, le jeu n'occupe plus toujours plus de mémoire à chaque partie. Chaque musique jouée restait pour toujours dans la mémoire de la page, environ 30 Mo par partie, et après quelques heures de tournoi le navigateur ralentissait. De plus, la liste des tournois ne redessine plus chaque ligne à chaque image, et la page d'un tournoi, pendant que des bots y jouent, se met à jour au plus une fois par seconde.
- Les noms longs ne sont plus coupés et ne débordent plus sur le texte voisin. Le nom du héros dans la liste des decks, celui de l'adversaire dans l'Arène et le nom du jeu dans l'en-tête du salon défilent lentement dans un sens puis dans l'autre, la description d'un deck tout prêt passe à la ligne, et le code du deck dans la fenêtre d'export s'affiche en entier. Les fenêtres des decks ont leur propre fond, et une erreur d'import reste dans sa fenêtre. Les cartes proposées dans l'Arène ne cachent plus la ligne des règles, le résultat de la dernière partie classée ne reste plus sur les écrans de l'Arène, l'interrupteur « Plein écran » se voit bien même éteint, l'indice du tutoriel se lit aussi sur le plateau clair, et le nom du jeu sur la page d'un tournoi est traduit.
- La table de jeu est plus nette. La quête et les secrets se placent en demi-cercle au-dessus du portrait du héros, et le compteur de la quête ne recouvre plus le cadre. Le compteur de mana a son propre fond devant la main : la dernière carte ne cache plus ses chiffres. « Abandonner la partie ? » s'ouvre dans une fenêtre à part, la table ne transparaît plus à travers l'image du résultat, le bouton « Tour adverse » reste dans la fenêtre et le compte à rebours du mulligan est plus grand. Un second clic droit ou un second toucher ferme les émotes. Une carte avec plus de six bulles d'aide les fait défiler lentement en boucle, de bas en haut. Les noms longs dans la fenêtre d'un tour de l'historique passent à la ligne.
- Spectateur et replays. L'horloge de la partie montre au spectateur le temps écoulé depuis le début, et non 0:00. Au lieu du bandeau « Spectateur », un œil se trouve sous le bouton des amis : appuyez dessus pour voir qui joue contre qui. Un chat replié en partie est étroit et se place à côté du nom du joueur, sans couvrir la main. Dans le lecteur de replays, la barre du bas contient le tour, les noms et le résultat, et le nom du joueur à côté de la table passe à la ligne entre les mots. Un nouveau nom sur le serveur ou dans le profil compte désormais 16 caractères au plus ; les anciens noms plus longs s'affichent avec « … ».

## [0.71.1] - 2026-11-13

### Corrigé
- Une partie ne se fige plus une demi-minute dans les grands jeux, comme Le Bois Maudit, la première fois qu’une carte inflige des dégâts ou soigne (le Kobold de bibliothèque qui frappe son propre héros le faisait) ou qu’une carte sans image doit être dessinée. Le jeu calculait alors les images dessinées de toutes les cartes d’un coup ; cela prend maintenant un instant.

## [0.71.0] - 2026-11-12

### Ajouté
- Un compteur d’images par seconde : l’interrupteur « Compteur de FPS » des paramètres (désactivé par défaut) les affiche en petit dans le coin supérieur gauche de chaque écran.
- Son Opus : tous les sons, répliques et musiques des packs sont maintenant en Opus, et le jeu les lit sur toutes les plateformes, navigateur compris. Meilleure qualité : voix 48 kbit/s, sons 96 kbit/s, musique 128 kbit/s.
- Les packs peuvent donner aux cartes des sons par rôle : visée (pendant le choix d’une cible), projectile, impact, déclenchement, révélation d’un secret, progression d’une quête, bris d’une arme ; musique de la main de départ, de la victoire et de la défaite. Une carte sans son propre son joue le son commun.

### Corrigé
- La musique du menu est de nouveau dans le jeu compilé : elle manquait dans les versions.
- Les pouvoirs héroïques, la révélation d’un secret, la progression d’une quête et le début du tour s’entendent de nouveau en partie ; le son « À vous de jouer » ne joue que pendant votre tour.

## [0.70.0] - 2026-11-12

### Ajouté
- **Onze nouveaux jeux, les extensions après Naxxramas.** Chacun contient toutes les cartes des jeux précédents (De base, Classique, Naxxramas et ainsi de suite dans l’ordre), et chaque carte est telle qu’au jour de sortie de l’extension : coût, caractéristiques, type, textes en 8 langues. Chaque jeu a ses modèles de decks de la méta de l’époque (10 à 19), des bots qui y jouent, son propre style et un symbole d’extension.
- Gobelins et Gnomes 2014 (cartes au 8 décembre 2014) : Méca, pièces détachées, Méga-furie des vents, Tête de Mimiron.
- Mont Rochenoire 2015 (2 avril 2015) : Dragons et cartes « si vous avez un Dragon en main », Empereur Thaurissan, Nefarian.
- Le Grand Tournoi 2015 (24 août 2015) : Exaltation, Joutes, pouvoirs héroïques améliorés.
- La Ligue des explorateurs 2015 (12 novembre 2015) : Découverte, Reno Jackson, Brann Barbe-de-Bronze.
- Les murmures des Dieux très anciens 2016 (26 avril 2016) : C’Thun et ses rituels, N’Zoth, Yogg-Saron et les douze changements de cartes Classiques de ce jour-là.
- Une nuit à Karazhan 2016 (11 août 2016, la première aile) : les Portails, Medivh, le Gardien et Atiesh, Prince Malchezaar, Barnes.
- Main basse sur Gadgetzan 2016 (1er décembre 2016) : Golems de jade, Kazakus, cartes de trois classes à la fois.
- Voyage au centre d’Un’Goro 2017 (6 avril 2017) : Quêtes et leurs récompenses, Adaptation, Élémentaires, serviteurs en sommeil.
- Chevaliers du Trône de glace 2017 (10 août 2017) : les cartes de héros Chevalier de la mort, Vol de vie, une Zombête faite de deux Bêtes.
- Kobolds et Catacombes 2017 (7 décembre 2017) : serviteurs posés directement du deck sur le plateau, pierres de sort qui grandissent, armes légendaires.
- Le Bois Maudit 2018 (12 avril 2018) : Écho, Ruée, cartes pour les decks aux coûts uniquement pairs ou impairs (Genn et Baku).
- Les nouveaux jeux ne sont pas dans les versions du client : les applications pour ordinateur, Android et navigateur n’ont pas grossi. Téléchargez un jeu depuis un serveur ou installez le fichier ClassicHS-x.y.z-<jeu>.cardpack de la page de la version. Chaque jeu est autonome et n’a besoin d’aucun autre : il porte les images des anciennes cartes, et les nouvelles cartes ont des images dessinées simples.
- Les cartes en main dont la condition est remplie en ce moment brillent en jaune : Combo, « si votre deck ne contient pas de cartes en double », « si vous avez un Dragon en main » et d’autres.
- Les cartes des extensions montrent leur symbole d’extension, aussi à côté de la grande carte ; la collection a un filtre par extension.
- Le plateau et l’historique du match montrent les nouvelles mécaniques : une Joute avec une carte de chaque deck, la progression d’une Quête à côté de son héros, les serviteurs en sommeil, un tour supplémentaire, les cartes de héros avec leur Armure, le Vol de vie, les cartes de plusieurs classes.
- Dans votre propre pack local avec les sons, les cartes légendaires ont leur musique : elle joue quand la carte est jouée, et la musique de fond baisse pendant ce temps.

### Modifié
- La mèche du tour brûle vers le bouton Fin du tour, comme dans Hearthstone.
- Chaque camp a au plus 5 Secrets, comme dans Hearthstone depuis 2014. Un sixième Secret ne peut pas être joué depuis la main, le Savant fou laisse son Secret dans le deck quand il y en a cinq, et la Mystique de Kezan détruit un Secret au lieu de le prendre.
- Un pack peut peser jusqu’à 1 Gio (2 Gio décompressé), dans le client et sur un serveur, le pack d’un joueur aussi. Le serveur lit un pack sur le disque par morceaux et ne le garde jamais entier en mémoire.
- Le serveur installe ses jeux fournis en arrière-plan : après une mise à jour, il accepte les joueurs tout de suite, et un nouveau jeu apparaît dans la liste dès qu’il a passé sa vérification.

### Corrigé
- Un bot qui ne peut pas jouer son coup (par exemple après une erreur dans le script d’une carte) ne le répète plus sans fin : il s’arrête avec une seule erreur.
- Le texte allemand du pouvoir héroïque amélioré du Paladin dans Classique n’affiche plus de crochets vides.

## [0.67.0] - 2026-11-11

### Ajouté
- Des bots dans les tournois : le créateur ajoute des bots d’un niveau choisi (Facile, Moyen, Difficile, Très difficile — deux de chaque sur le serveur) jusqu’à la limite de joueurs et peut les retirer. Les bots apportent des decks du jeu, acceptent leurs matchs, bannissent, choisissent un deck et jouent chaque partie jusqu’au bout ; leurs matchs ont lieu en même temps. Le créateur peut toujours regarder les matchs du tournoi ; les replays sont gardés. Un bot pris dans un autre tournoi n’est libre qu’à la fin de celui-ci.

## [0.66.0] - 2026-11-10

### Ajouté
- Panneau d’administration, page d’un joueur : par jeu — le rang (rang, étoiles, Légende, série, MMR cachés ; retour au début de saison), les réglages du jeu, les decks (leurs cartes, copier le code, ajouter depuis un code vérifié par les règles, renommer, supprimer, copier vers un autre joueur) ; la course d’Arène (victoires, défaites, remise à zéro, fin) ; le tag. Les changements parviennent tout de suite au joueur s’il est en ligne et vont au journal. Le code d’un deck (format Hearthstone) peut être copié partout où le panneau montre des decks : statistiques, page d’un match, participants d’un tournoi.

## [0.65.0] - 2026-11-10

### Ajouté
- Très difficile sur le serveur : les bots de l’admin peuvent jouer à ce niveau, et une Légende en partie classée qui attend longtemps un adversaire reçoit un bot automatique Très difficile au lieu de Difficile (3 secondes par décision sur le serveur).

## [0.64.0] - 2026-11-10

### Modifié
- Le bot Très difficile de l’entraînement est plus fort : il cherche un plan pour tout le tour (recherche en faisceau), regarde la réponse adverse et son propre tour suivant, et juge les positions avec un modèle appris sur 2000 parties. Il gagne 60 % des parties contre Difficile (400 parties sur 19 decks) et 72 % contre Moyen. Comme avant, il réfléchit jusqu’à 6 secondes par décision et a fini 10 secondes avant la fin de son tour.

## [0.63.0] - 2026-11-10

### Ajouté
- Panneau d’administration, statistiques : une matrice classe contre classe (taux de victoire de la ligne contre la colonne, parties, du rouge au vert, miroirs sur la diagonale, total de chaque classe) ; des périodes passées au choix — hier, tout jour passé, semaine, mois, année. Les statistiques journalières des decks et des cartes sont gardées 400 jours ; les statistiques prennent presque deux fois moins de place.

## [0.62.0] - 2026-11-10

### Ajouté
- Panneau d’administration : la version du serveur dans le coin de chaque page ; le tableau de bord montre la place prise par la base de données et le stockage des packs.
- Panneau d’administration : le replay de toute partie directement sur sa page — Play l’ouvre en bas comme dans le client (une version web réduite au seul lecteur de replays ; elle prend le pack du jeu sur le serveur). Il se ferme avec sa croix ou sur une autre page.
- Panneau d’administration : des statistiques façon HSReplay par jeu — taux de victoire des classes par mode et par rang, les 20 meilleurs decks et les 5 meilleurs de chaque classe, les cartes (dans combien de decks, copies, taux de victoire des decks, fréquence de jeu et taux de victoire une fois jouée, la mulligan : gardée ou remplacée), pour cette heure, ce jour, cette semaine, ce mois, cette année et depuis toujours, avec des graphiques et les noms anglais des cartes. Mises à jour après chaque partie ; les parties déjà jouées viennent de leurs replays.

## [0.61.0] - 2026-11-10

### Ajouté
- Les bots du serveur jouent à tous les jeux du serveur, pas seulement Classique : tout jeu fourni ou envoyé. Si aucun adversaire n’est trouvé dans le délai fixé dans le panneau d’administration, un bot arrive avec un deck des modèles de ce jeu (ou le deck de départ d’une classe) et joue avec ses cartes.
- L’entraînement retrouve le bot Très difficile — le premier bot difficile : il pèse chaque action dans jusqu’à 200 hypothèses sur les cartes cachées et tout le tour adverse. Il réfléchit tant qu’il reste plus de 10 secondes à son tour, puis prend le meilleur trouvé et finit le tour vite : il ne bloque jamais et ne saute aucun tour.

## [0.60.0] - 2026-11-10

### Ajouté
- **Un nouveau jeu, Naxxramas 2014** : toutes les cartes De base et Classique et les 30 cartes de la Malédiction de Naxxramas avec leurs jetons, chacune comme à la sortie de l’aventure (22 juillet 2014) : Croque-mort +1/+1, Crache-vase 3/5, Réincarnation à 2, pas de type Mort-vivant, l’Arc de l’aigle ne grandit qu’avec vos Secrets (patch 1.1.0.6024).
- Nouvelles mécaniques dans le moteur : Râles d’agonie doublés (Baron Vaillefendre), Toxicité (Maexxna), les serviteurs morts ce tour reviennent (Kel’Thuzad), les sorts adverses coûtent plus (Horreb), Feugen et Stalagg, Savant fou, Graines empoisonnées, Réincarnation et d’autres.
- 10 modèles de decks de la méta 2014, des bots qui jouent à Naxxramas, son propre style (menu, plateau, écrans de résultat) et des illustrations 2D simplifiées pour les nouvelles cartes ; il s’installe comme un pack normal et est sur le serveur.

## [0.51.0] - 2026-11-10

### Modifié
- Les cartes Classique et De base sont comme en juin 2014 (le dernier patch avant Naxxramas), d’après les données du jeu de l’époque et l’historique du Hearthstone Wiki : Chef des Défias 2/2 ; Plaie funeste inflige 2 et invoque l’un des six démons de 2014 ; l’Arc de l’aigle grandit avec tout Secret révélé ; la Sœur hilare coûte 3 ; la Succube est de retour (et non le Traqueur gangrené) ; l’Ombre du néant disparaît en fin de tour ; les Méca et Morts-vivants de 2014 n’ont pas de type ; 37 textes et plus de 40 noms comme en 2014 dans toutes les langues.
- Nozdormu fonctionne : tant qu’il est sur le plateau, un tour dure 15 secondes — sur un serveur, en entraînement contre le bot et en partie par code (avec la mèche).

### Ajouté
- Les voix originales des cartes et des héros dans votre pack local : le son et la réplique d’un serviteur quand il arrive, attaque et meurt, les sons des sorts, les émotes et répliques des héros (pas assez de mana, ne peut pas attaquer, début de partie). Le pack est construit localement (tools/fetch_original_sounds.py, pack.py --sound-set et --voice) et n’est envoyé nulle part.
- Dans votre pack local d’illustrations : les illustrations de 2014 des cartes qui ont changé depuis (Succube, Harpie Furie-des-vents, Gardienne des secrets, Éviscération, Morsure, Tir mortel, Fracassement de crâne).

### Corrigé
- Les effets pendant une attaque se produisent à mi-chemin : l’attaque s’arrête, le Secret se révèle et agit entièrement (Noble sacrifice — l’attaque va dans le Défenseur, Détournement — vers la nouvelle cible, Piège givrant — l’attaquant revient en main, Vaporisation — l’attaquant meurt en chemin, Piège explosif), et le soin de la Championne en vrai-argent aussi à mi-chemin.
- Le Bouclier divin éclate au même moment où l’attaquant subit ses dégâts.
- La durabilité d’une arme sous celle de sa carte est rouge, comme une santé blessée.
- Les dégâts des sorts sur un serviteur ont un nouvel effet magique ; un serviteur endormi émet des z verts ; les effets cachés (Corruption et autres) sont marqués sur le serviteur et décrits dans sa grande carte.
- Les cartes défaussées s’envolent vers le haut et brûlent ; une carte copiée de la main adverse vient de cette main.
- Le pack d’un joueur sur un serveur peut peser jusqu’à 128 Mio (comme dans le client).

## [0.50.0] - 2026-11-09

### Ajouté
- **Tournois** sur un serveur : chacun en crée un depuis « Tournois » dans le menu du jeu. Formats : élimination (une ou deux vies, avec un tableau des perdants), système suisse, toutes rondes, équipes (Scheveningen). Séries Conquest ou Last Hero Standing, de Bo1 à Bo7, avec ou sans bannissements. Inscription, decks de classes différentes, le tableau, les places avec des médailles pour les 3 premiers, onglets À venir, Terminés, Fermés. Une minute pour chaque étape d’un match (accepter la partie, bannir, choisir un deck).
- **Replays** : chaque partie sur un serveur est gardée ; les 10 dernières sont dans « Replays » du menu du jeu. On les regarde en avançant par tour et par action, les deux mains visibles. Export et import d’un fichier de replay.
- **Regarder** la partie d’un ami : « Regarder » dans la liste d’amis. En tournoi, le créateur et les joueurs éliminés peuvent regarder les matchs mains visibles, si le créateur l’autorise.
- **Inscription par clé d’invitation** : l’admin l’active dans le panneau d’administration, crée des clés (une note, un nombre d’utilisations) et voit qui est venu avec quelle clé.
- Dans le panneau d’administration : le délai avant qu’un bot remplace un adversaire réel (de 0 à 10 minutes), les pages des clés d’invitation et des tournois, le téléchargement de le replay d’une partie.
- Parallaxe dans le menu principal : l’image, les particules et la poussière suivent la souris ou l’inclinaison du téléphone.

## [0.42.2] - 2026-11-05

### Modifié
- Écran tactile : on ne peut plus tirer une carte directement de la petite main. Le premier toucher ouvre seulement la main (comme en 0.42.0).

## [0.42.1] - 2026-11-05

### Corrigé
- La recherche d’une partie sur un serveur avec un deck gardé sur le serveur ne finissait jamais : le serveur refusait le deck à cause d’un champ de notes. Le client ne l’envoie plus, le serveur accepte ces decks, et un refus arrête la recherche.
- Les parties sur un serveur (Arène, classée, non classée) se figeaient quand un serviteur arrivait sur le plateau : les numéros de la réponse du serveur ne correspondaient pas à ceux de la table.
- Un deck plein ne cache plus le minuteur de la partie : la pile grandit vers le bas.
- Un serviteur lâché sur le plateau pendant une animation se place tout de suite à sa place et y attend, au lieu de retourner dans la main.
- Écran tactile : tu peux tirer une carte de la petite main tout de suite, sans toucher d’abord pour l’ouvrir.

## [0.42.0] - 2026-11-03

### Ajouté
- Écran tactile (Android et navigateurs) : la main attend, petite, en bas à droite ; un toucher l’ouvre, un toucher à côté la referme.
- Écran tactile : toucher une carte de la main ne fait que la montrer. Une carte n’est jouée que si tu la glisses au-dessus du tiers inférieur de l’écran ; lâchée plus bas, elle retourne dans la main.
- Écran tactile : toutes les listes (decks, collection, jeux, serveur, amis, chat, historique, etc.) défilent au doigt, même si le geste commence sur un bouton ; un geste rapide continue sur sa lancée.
- Écran tactile : un appui long montre l’info-bulle (les cartes d’un deck, le tien et celui de l’adversaire ; pourquoi un deck n’est pas jouable ; à quoi servent les boutons) et sert de clic droit (les émotes de ton héros).
- Écran tactile : dans la collection et le draft de l’Arène, un toucher ajoute la carte ; un appui long ne fait que la montrer.

### Modifié
- Le deck sur la table est nettement plus épais avec beaucoup de cartes et plus mince avec peu.

### Corrigé
- Un serviteur que tu poses reste à la place choisie pendant que son Cri de guerre agit, et ne bouge plus après (avant, il repartait un instant vers la main puis revenait).

## [0.41.1] - 2026-11-03

### Corrigé
- « Envoyer un jeu » sur un serveur propose maintenant aussi ta propre version d’un jeu que le serveur a déjà (mêmes règles, tes propres images) : par exemple Classic avec ton propre jeu d’illustrations.

## [0.41.0] - 2026-11-03

### Ajouté
- Un tutoriel pour Neonfall : six missions avec leurs boss, de la première carte à toutes les mécaniques du jeu, en huit langues.
- Ajouter un jeu depuis un fichier montre ce qui se passe : lecture du fichier avec une barre de progression, puis les vérifications.

### Corrigé
- Les lettres russes ne s'affichaient pas dans le pack Classic : sa police de titre n'a pas le cyrillique. Les lettres manquantes viennent maintenant de la police du client, et le titre du menu du jeu est écrit en capitales.
- Un serviteur avec un Cri de guerre se pose d'abord sur le plateau (les autres s'écartent), puis son Cri de guerre agit, puis il s'installe.
- Une carte piochée par une autre carte (Ingénieur novice) vient du deck, pas du serviteur.
- Le jeu d'images propre à un pack importé (construit depuis le dossier de son auteur) peut maintenant être choisi.

## [0.40.0] - 2026-11-03

### Modifié
- Le jeu s'appelle **Classic Heroes Showdown** (en bref Classic HS). C'est maintenant un moteur de jeux de cartes : chaque jeu est un pack avec ses règles, ses cartes, son style, sa musique, son tutoriel et ses modèles de decks.
- Un nouveau menu : Jouer, Paramètres, Quitter. Jouer → Direct (la bibliothèque de jeux, puis le menu du jeu choisi dans son style) ou Serveur (connexions, identification, l'accueil du serveur avec amis et jeux du serveur).
- Paramètres généraux : langue, volume, dos de carte, vitesse d'animation, tremblement, plein écran. Les jeux d'images et de musique se choisissent par jeu (gardés sur le serveur en mode serveur) ; les outils de débogage sont dans les paramètres à l'intérieur d'un jeu.
- Les decks sont gardés par jeu ; sur un serveur ce sont les decks serveur de ce jeu, et les decks locaux peuvent y être copiés. Plus de decks tout faits dans la liste : un nouveau deck part de zéro ou d'un modèle du pack.
- Le tutoriel et les effets de scène (pluie, neige, braises) font maintenant partie du pack. Le style taverne est passé dans le pack Classic ; le client lui-même a un style neutre.

### Ajouté
- Outils de pack dans la bibliothèque : construire un jeu depuis un dossier, le vérifier (fichiers, JSON, scripts Lua avec numéro de ligne, images, traductions, tutoriel), jouer des parties d'essai entre bots, l'installer.
- Le site a une section « Pour les développeurs » : créer son jeu, scripts de cartes en Lua, référence de l'API du moteur, vérifier et tester, une carte interactive de l'architecture. La page d'accueil est au style Neonfall.
- À la mise à jour, les paramètres se déplacent seuls : jeux d'images et de musique vers Classic, serveurs vers les connexions, vos decks vers leur jeu.

## [0.32.0] - 2026-11-02

### Ajouté
- Les decks peuvent être gardés sur le serveur de jeu : le symbole nuage sur un deck. Le deck est enregistré à chaque modification et apparaît sur vos autres appareils après connexion.
- Un nouveau jeu d'images « 2D simple » pour Neonfall.
- Téléphones : un appui long sur un champ ouvre un menu (Coller, Tout sélectionner, Copier, Couper) ; le mot de passe de connexion a un bouton Coller.

### Corrigé
- Les coups se jouent dans l'ordre, étape par étape : la carte de l'adversaire sort de sa main, une flèche montre sa cible, chaque effet est montré à part (Projectiles des arcanes et Bombardier fou touchent un par un). Cela marche dans les deux sens et en animation rapide.
- Mulligan : les cartes remplacées vont au deck, les nouvelles prennent leur place, puis la Pièce apparaît, et les cartes vont en main dans le même ordre.
- Android : un mot de passe copié ne pouvait pas être collé dans le champ de connexion.
- Pendant la recherche d'une partie serveur, seul Annuler fonctionne : les autres modes, l'Arène, la déconnexion et le changement de jeu attendent l'annulation.
- La version web ne charge plus une ancienne version en cache : une nouvelle version est prise lors d'un rechargement normal.

## [0.31.0] - 2026-10-30

### Ajouté
- Entraînement contre un bot intelligent au niveau choisi : facile, moyen ou difficile. C'est le même bot que sur le serveur ; il ne voit que ses propres cartes. Il fonctionne sur toutes les plateformes et hors ligne ; le bot réfléchit en arrière-plan, le jeu ne se fige pas.
- Serveur : un joueur qui attend seul 30 secondes en file classée, normale ou d'arène reçoit un auto-bot pour une partie. Sa force suit la cote cachée du joueur ; en arène, les victoires de la session.
- Les bots d'arène prennent un héros au hasard parmi les trois ; le bot facile choisit les cartes au hasard, le moyen surtout les meilleures, le difficile toujours les meilleures selon sa courbe de mana.
- Survoler une carte montre les cartes qu'elle crée ou invoque (jetons, transformations, cartes Choix des armes, pouvoir héroïque).
- L'éditeur de deck affiche la courbe de mana au-dessus de la liste des cartes.

### Corrigé
- Les bots du serveur ne se figent plus pendant des minutes sur un plateau plein et ne perdent plus à cause de coups en retard. Un coup arrivé après la fin du tour est refusé sans pénalité, ce qui protège aussi les joueurs à connexion lente.
- Le moteur de règles est plus rapide : copier une partie environ 10 fois, un coup 3,5 fois.

## [0.30.0] - 2026-10-26

### Ajouté
- Le jeu par codes (en direct, sans serveur) fonctionne désormais non seulement dans le navigateur, mais aussi sous Windows, macOS, Linux et Android. On peut aussi jouer entre plateformes, par exemple navigateur contre Android.

### Corrigé
- Firefox : Ctrl+V et Cmd+V ne collaient pas le texte dans les champs, et un clic sur un champ ouvrait un menu « Coller ». Le collage fonctionne, et le menu n’apparaît plus.

## [0.29.2] - 2026-10-25

### Corrigé
- Android : l'application ne pouvait pas joindre un serveur de jeu — connexion, inscription, jeu en ligne, téléchargement de jeux. Il manquait l'autorisation d'accès à Internet ; elle est là, et la compilation la vérifie.

## [0.29.1] - 2026-10-24

### Ajouté
- Administration du serveur : sa propre icône d'onglet — la tuile dorée au losange sombre du logo.

## [0.29.0] - 2026-10-24

### Ajouté
- Des bots sur le serveur : le serveur fait jouer ses propres joueurs de Classic — en classé, en partie libre et en Arène — pour qu'il y ait toujours quelqu'un contre qui jouer. L'administration du serveur a une nouvelle page « Bots » : nombre, force (facile, moyen, fort), modes, horaires et pauses ; démarrage et arrêt à chaud ; ce que fait chacun, sa partie vue par lui, sa dernière décision et son journal.
- Les bots jouent honnêtement : comme tout joueur, par le même protocole, et ne voient que leur côté ; ils estiment les cartes cachées de l'adversaire par les probabilités.

## [0.28.4] - 2026-10-24

### Ajouté
- Un nouvel ensemble d'images pour Classic, « Photoréaliste » : les 534 cartes en style photoréaliste avec très peu de détails. À choisir dans Jeux → Classic 2014 → Images des cartes (ou dans les paramètres).

### Corrigé
- Android : le jeu ne reste plus bloqué sur l'écran de démarrage. La compilation compressait les jeux intégrés (packs) dans l'APK et Android mettait des minutes à les lire ; ils sont maintenant stockés sans compression et le jeu s'ouvre en quelques secondes.
- Navigateur : Ctrl+V (Cmd+V) dans un champ de texte colle le contenu actuel du presse-papiers. Le premier collage donnait le contenu précédent (ou rien), par exemple pour un mot de passe copié depuis un gestionnaire de mots de passe.
- Android : le champ du mot de passe est marqué comme tel, le clavier et le gestionnaire de mots de passe peuvent proposer le mot de passe enregistré ; l'adresse du serveur a un clavier pour les adresses.
- Téléphones : le champ de texte remonte au-dessus du clavier à l'écran ; le clavier cachait les champs en bas de l'écran et l'on ne voyait pas ce que l'on tapait. L'aide de la liste des serveurs ne passe plus sous le bouton « Fermer ».

## [0.28.3] - 2026-10-24

### Corrigé
- Android : la bibliothèque des règles du jeu est compilée pour des pages mémoire de 16 Ko (téléphones Android 15 et plus récents). Ces téléphones lançaient le jeu en mode de compatibilité, ou pas du tout.
- Plus de serveur par défaut : le jeu démarre et se joue sans serveur ; ajoutez-en un plus tard dans Paramètres → Serveurs de jeu (ou avec le bouton du serveur dans Partie en ligne).

## [0.28.2] - 2026-10-23

### Ajouté
- Un nouvel ensemble d'images pour Classic, « Peint simple » : les 534 cartes en illustrations peintes avec très peu de détails. À choisir dans Jeux → Classic 2014 → Images des cartes (ou dans les paramètres).

## [0.28.1] - 2026-10-19

### Ajouté
- Un nouvel ensemble d'images pour Classic, « Dessin animé 2D » : les 534 cartes dans un style dessin animé à plat. À choisir dans Jeux → Classic 2014 → Images des cartes (ou dans les paramètres).

## [0.28.0] - 2026-10-16

### Ajouté
- Un nouveau jeu, Neonfall : du cyberpunk dans Vesper Arc, ville engloutie. Trois champions (Iris Null, Mother Rust, Director Vale), 60 nouvelles cartes, ses propres images, sons, musiques, polices et un style néon. C'est le jeu par défaut du serveur.
- Un écran « Jeux » : choisir le jeu, ses ensembles d'images, de sons et de musique, ajouter son propre jeu depuis un fichier .cardpack (aussi dans le navigateur), supprimer ceux téléchargés.
- En jeu direct avec des codes, un ami peut vous envoyer un jeu qui vous manque : accord, transfert avec progression, vérification d'intégrité.
- Plusieurs serveurs de jeu dans les paramètres, chacun avec sa connexion et ses amis. Se connecter au même compte ailleurs ferme l'ancienne session (« Vous vous êtes connecté sur un autre appareil »).
- Le serveur distribue les jeux : files, rangs et Arène par jeu ; une partie amicale sur le jeu d'un ami, téléchargé avec accord.
- Une vérification de la signature Android : python3 tools/android_keystore_check.py ouvre une page qui vérifie les secrets GitHub et crée une nouvelle clé.

### Modifié
- Le moteur ne sait plus rien de Hearthstone : tout le jeu — règles, cartes, leur logique dans un petit Lua, textes, images, sons, rangs, minuteurs — tient dans un .cardpack. Classic 2014 est devenu un tel paquet, vérifié sur 7833 parties enregistrées : les résultats sont identiques au bit près.
- Le protocole du jeu direct passe en version 3 : les anciennes versions ne peuvent pas jouer avec celle-ci.

## [0.27.1] - 2026-10-15

### Corrigé
- Les versions Windows et Linux se lancent de nouveau : le module des règles est maintenant livré à côté du jeu. Windows est un .zip (ClassicHS.exe avec le .dll à côté) ; l'AppImage le contient. Les images de la documentation ne finissent plus dans le jeu.

## [0.27.0] - 2026-10-15

### Ajouté
- Serveur de jeu : un nouveau salon dans le style du jeu — boîtes de decks avec les héros, un sélecteur Normale/Classée, la médaille de rang avec ses étoiles, un grand bouton Jouer ; l'Arène avec le ticket, de grands portraits de héros, le draft et l'écran de la course jusqu'à 12 victoires.
- La connexion au serveur est retenue : le jeu se connecte tout seul au démarrage. Tant que vous êtes connecté, chaque écran a un bouton d'amis : qui est en ligne, cherche une partie ou joue, les demandes, des fenêtres de discussion par-dessus le jeu et des invitations à accepter depuis n'importe où.
- Un nouveau panneau d'administration du serveur : un tableau de bord en direct, un journal d'événements avec filtres (connexions, messages, coups, erreurs), les parties et leurs coups en temps réel, les comptes, les conversations ; thèmes sombre et clair.

### Modifié
- Toutes les règles du jeu sont maintenant dans un seul module en Rust : il tourne dans le jeu sur toutes les plateformes (en WebAssembly dans le navigateur) et sur le serveur ; la fenêtre du jeu ne fait plus que dessiner. Les règles ont été vérifiées sur 7833 parties enregistrées : les résultats sont identiques à l'ancien moteur au bit près.
- Parties par le serveur : le serveur mène la partie et n'envoie à chacun que ce qu'il peut voir — les cartes cachées de l'adversaire n'arrivent jamais sur votre ordinateur. Le minuteur du tour tourne sur le serveur ; après une coupure, vous pouvez revenir dans la partie.
- Jeu direct avec des codes : les deux jeux vérifient chaque coup ; s'ils diffèrent, la partie s'arrête pour les deux avec le message « quelque chose ne colle pas » (personne n'est banni). Les anciennes versions ne peuvent pas jouer avec celle-ci.

## [0.26.1] - 2026-10-15

### Corrigé
- Dans le jeu téléchargé pour Windows, macOS, Linux et Android, « Partie en ligne » fonctionne maintenant : on peut y jouer par un serveur de jeu. Le jeu direct avec des codes reste réservé à la version navigateur.

## [0.26.0] - 2026-10-15

### Ajouté
- Un serveur de jeu (expérimental, facultatif) : Partie en ligne → « Par un serveur de jeu ». Un compte avec mot de passe, parties normales et classées (les 25 rangs de 2014 et Légende, étoiles, une nouvelle saison chaque mois ; une cote cachée trouve un adversaire de même niveau), l'Arène jusqu'à 12 victoires ou 3 défaites, amis par tag, messages, invitations à une partie amicale et blocage. Le serveur vérifie chaque coup avec les règles du jeu lui-même. L'adresse du serveur est dans Paramètres → « Serveur de jeu » (ws://localhost:7377 par défaut). Le serveur (Rust, dossier server/) n'est hébergé nulle part : vous le lancez vous-même ; chaque version contient le serveur pour Windows, macOS et Linux. Le jeu direct avec des codes reste comme avant.

## [0.25.1] - 2026-10-15

### Corrigé
- Les Secrets de l'adversaire s'affichent en haut de son portrait, comme les vôtres (ils étaient dessous).

## [0.25.0] - 2026-10-15

### Ajouté
- Des versions pour toutes les plateformes : chaque version reçoit une publication GitHub avec le jeu pour Windows (.exe), Linux (.AppImage), macOS (.zip), Android (.apk) et la version web (.zip). Le site y renvoie : « Télécharger le jeu ».

## [0.24.1] - 2026-10-12

### Modifié
- Les decks de base ont quitté les listes de decks : chaque classe a un deck classique. Un deck de base n'apparaît que pour une classe sans deck classique (aucune aujourd'hui). Les decks de base non modifiés quittent une fois les decks enregistrés ; les decks modifiés restent.

## [0.24.0] - 2026-10-12

### Ajouté
- Paramètres → Ensemble musical : générée ou libre (CC0) — airs de taverne médiévale de RandomMind : « Minstrel Dance » au menu, « The Old Tower Inn », « King's Feast » et « The Bard's Tale » en partie. Les sons restent les sons générés.

## [0.23.3] - 2026-10-12

### Modifié
- Le mulligan comme dans l'original : les cartes choisies partent dans le deck, les nouvelles prennent leur place et restent devant vous (« En attente de l'adversaire… ») ; quand l'adversaire a choisi, la Pièce apparaît à côté pour le second joueur, puis toutes les cartes descendent en main dans le même ordre, et seulement ensuite la carte du premier tour est piochée. La main sous l'écran de mulligan est cachée.
- Le bouton du suivi de deck est sous le bouton du menu et ne cache plus les cristaux de mana de l'adversaire.

## [0.23.2] - 2026-10-12

### Modifié
- Une carte Combo jouable en main brille en jaune au lieu de vert dès qu'une carte a été jouée ce tour-ci (son Combo s'appliquera).
- La Pièce arrive toujours avec sa propre animation — elle tourne dans une lumière dorée puis va en main — même si l'adversaire a fini son mulligan plus tard, et pour les deux joueurs.

## [0.23.1] - 2026-10-12

### Corrigé
- Le bouton qui coupe l'adversaire montre l'état : « Couper le son », et « Rétablir le son » tant que l'adversaire est coupé.

## [0.23.0] - 2026-10-12

### Modifié
- Mulligan : après « Confirmer », les nouvelles cartes arrivent tout de suite en main, sans attendre l'adversaire, et prennent la place des cartes remplacées — la main garde l'ordre de l'écran de mulligan ; puis « En attente de l'adversaire… ». En ligne, tout reste synchronisé : le mélange du mulligan utilise le flux aléatoire propre à chaque joueur.
- Le minuteur du mulligan en ligne n'a pas de mèche : pendant les 10 dernières secondes, des chiffres rouges s'affichent sous « Confirmer ».
- Ce que survole l'adversaire n'efface plus votre propre lueur : le vert ou le jaune reste, avec un léger anneau rouge autour.
- Une carte brûlée par une main pleine brûle avec le shader seul, sans les triangles qui montent.

## [0.22.0] - 2026-10-12

### Ajouté
- Une file d'ordres : l'action suivante peut être donnée sans attendre la fin de l'animation précédente — jouer une carte, attaquer, utiliser le pouvoir héroïque, finir le tour. Les ordres attendent dans une file (marqués en jaune) et s'exécutent un par un après les animations, dans l'ordre ; la possibilité d'un ordre est vérifiée après ceux déjà en file. Si un ordre devient impossible (le tour est fini), la file est annulée avec une indication. Le tutoriel n'a pas de file.

### Modifié
- La mèche du tour brûle sans la ligne pointillée de cendres derrière elle.

## [0.21.1] - 2026-10-12

### Modifié
- Partie en ligne : tout ce que l'adversaire survole brille en rouge — serviteurs, héros, pouvoirs héroïques, armes, Secrets et la carte levée dans sa main (avant, seulement les serviteurs, en blanc).

## [0.21.0] - 2026-10-12

### Ajouté
- Règles de l'Arène : avant les héros, l'hôte choisit pour les deux « Un seul deck pour toute l'Arène » ou « Un nouveau deck à chaque partie » ; le second a un réglage « Les joueurs peuvent garder leur deck au lieu d'une nouvelle sélection ». S'il est activé, après chaque partie chacun choisit « Construire un nouveau deck » ou « Garder mon deck », et l'adversaire voit que le joueur décide. L'invité attend le choix et voit les règles ; le score reste visible pendant une nouvelle sélection.

### Modifié
- Arène : les cartes légendaires sortent deux fois plus souvent (2 % par choix normal, 8 % aux choix 1, 10, 20 et 30), les épiques une fois et demie plus souvent (7,5 % et 27 %).

## [0.20.1] - 2026-10-12

### Modifié
- Les images du résultat sont compressées : le téléchargement repasse à environ 61 Mo (64 Mo en 0.20.0).

## [0.20.0] - 2026-10-12

### Ajouté
- L'Arène avec un ami en ligne : Partie en ligne → Arène. Chacun prend un héros parmi trois et construit 30 cartes comme dans l'Arène de 2014 : trois cartes d'une rareté par choix (de base et commune comptent pour une), rare ou mieux aux choix 1, 10, 20 et 30, cartes de classe une fois et demie plus fréquentes, sans limite de copies. La liste du deck à droite, la courbe de mana en bas à gauche, la progression de l'adversaire en haut à droite (héros choisi ou non, cartes, prêt ; jamais le héros ni les cartes). Quand les deux appuient sur « Prêt », une série en trois victoires commence ; après chaque partie, le salon avec le score ; on peut abandonner l'Arène ou quitter vers le menu à tout moment.
- Le résultat d'une partie de votre point de vue — Victoire !, Défaite ou Match nul — sur une image semi-transparente (en ligne, il était écrit « Le joueur N gagne »).

### Vérifié
- Match nul : des Flammes infernales qui tuent les deux héros donnent un match nul, et les deux héros volent en éclats.

## [0.19.5] - 2026-10-12

### Corrigé
- Site : la section sur le code ouvert affichait « {tests} » au lieu du nombre de tests.

## [0.19.4] - 2026-10-12

### Ajouté
- Un lien vers le site dans Telegram, WhatsApp, Discord, Slack et d'autres messageries affiche un aperçu avec la capture principale du jeu (une partie), le titre et une description.

## [0.19.3] - 2026-10-12

### Ajouté
- Site : la version du jeu et un bloc « Nouveautés » (les dernières entrées du journal dans la langue de la page), une section « En partie », des questions et réponses (configuration, téléphones, où sont gardés les decks, jouer hors ligne, installer comme application, ce qu'envoie le jeu en ligne, signaler un bug), une section sur le code ouvert ; le lien du journal ouvre la langue de la page ; sur téléphone, la page ne défile plus de côté.

## [0.19.2] - 2026-10-12

### Modifié
- Le site et le README correspondent au jeu : entraînement avec choix du deck et du héros du bot, dix decks Classic célèbres, le relais du jeu en ligne, outils de débogage dans les paramètres, émotes dans les mots des héros, jeux d'illustrations et dos de carte ; les étapes en ligne reprennent les noms des boutons du jeu ; les affirmations dépassées sont retirées (aucun serveur, tout l'art dessiné par le code).

## [0.19.1] - 2026-10-12

### Modifié
- Site : nouvelles captures (historique par tours, suivi de deck, leçons avant les missions, outils de débogage ; la page russe montre des captures russes), textes à jour et taille du téléchargement (environ 61 Mo). Sur téléphone, un toucher agrandit une carte de l'éventail, un double toucher la retourne.

## [0.19.0] - 2026-10-12

### Ajouté
- Au premier lancement, le jeu demande de choisir la langue ; celle du système est mise en avant.

## [0.18.5] - 2026-10-12

### Modifié
- Les dégâts aléatoires sur plusieurs cibles (Projectiles des Arcanes, Courroux vengeur, Bombardier fou, Flèches multiples, Éclair fourchu, etc.) partent un projectile à la fois ; la vie de la cible baisse à chaque coup.

## [0.18.4] - 2026-10-12

### Ajouté
- Insaisissable : le serviteur est enveloppé d'une brume dorée chatoyante, et le mot a sa fenêtre d'aide (sorts et pouvoirs héroïques ne peuvent pas le cibler).

## [0.18.3] - 2026-10-12

### Ajouté
- Les cartes brûlées (main pleine) et les dégâts de fatigue apparaissent dans l'historique à gauche : une tuile avec image et explication au survol.

### Corrigé
- Tutoriel : Chroniqueur Cho ne peut pas être attaqué tant qu'il a des serviteurs.

## [0.18.2] - 2026-10-12

### Modifié
- La synthèse vocale est retirée : le jeu ne lit plus les noms et les emotes ; les réglages Voix et Parole sont supprimés. Les répliques des héros s'affichent en texte dans des bulles dont la pointe vise le héros.

### Corrigé
- Une case cochée perdait son fond sous la souris.

## [0.18.1] - 2026-10-12

### Ajouté
- Éditeur de scène : zones Secrets et Arme, le choix de qui joue en premier, et les jetons dans la liste des cartes.

## [0.18.0] - 2026-10-12

### Modifié
- Les outils de débogage sont passés dans les paramètres et forment un écran à onglets : « Scène » (construire une scène à la souris : héros, mana, dégâts, armure, main, plateau, deck ; le JSON à côté ; le mode en boutons radio), « Test d'interactions » (des scénarios prêts pour chacune des 534 cartes, 1108 en tout : on choisit une carte et un scénario, et il se joue dans une vraie partie avec tous les effets et sons), « Test de cartes » et « Test d'effets ».

## [0.17.1] - 2026-10-12

### Ajouté
- En cas de défaite, le portrait du héros vole en éclats.
- Les symboles d'éclair et de poison restent immobiles et s'animent avec un léger son quand leur effet se déclenche.

### Corrigé
- Tutoriel : « Mission suivante » ouvre les explications dans un écran à part ; l'écran de récompense ne bloque plus.

## [0.17.0] - 2026-10-12

### Ajouté
- L'historique à gauche est séparé par tours (« Tour N » à la couleur du joueur) ; au survol d'une action, on voit ce qu'elle a fait et à qui : dégâts, soins, bonus, gel, silence, morts, invocations, armes équipées, ainsi que les cris de guerre et râles d'agonie déclenchés. Les cartes cachées de l'adversaire restent cachées.
- Le suivi de deck a son propre bouton à côté du menu : « Votre deck » avec images, ×2, cartes épuisées assombries et la probabilité de piocher chaque carte ; « Joué par l'adversaire », une liste qui grandit avec ×2.

## [0.16.2] - 2026-10-12

### Corrigé
- Tutoriel : après une victoire, « Mission suivante » ouvrait les explications sous l'écran de récompense et l'écran se bloquait.

## [0.16.1] - 2026-10-12

### Ajouté
- Sous le bouton « Fin du tour » : la durée de la partie et, en ligne, le temps restant du tour.
- Tout ce qui est sur la table s'éclaire sous la souris ; une arme se retourne quand ce n'est pas le tour de son héros.
- Serviteurs et héros disent leurs répliques (en jeu, en attaque, à la mort, emotes, début de partie, abandon) quand un enregistrement existe ; les emotes des héros sont dites avec leurs propres mots.

### Modifié
- La mèche du minuteur est une corde torsadée avec une braise, des étincelles et de la fumée.
- Une carte brûlée se consume depuis les bords avec un liseré incandescent.
- Un coup sur un héros : un nombre de dégâts plus grand ; plus de 5 dégâts secouent plus fort avec un son lourd.
- Un héros qui peut attaquer brille davantage.

## [0.16.0] - 2026-10-11

### Ajouté
- Menu principal : Jouer ouvre un sous-menu avec le jeu en ligne, l'entraînement et le tutoriel.
- Entraînement par étapes : choisir un deck dans une liste avec les portraits des héros (ou aller aux decks), puis l'adversaire dans une grille 3×3, puis Jouer.
- Jeu en ligne par étapes : nom, deck, Créer une partie ou Rejoindre ; les codes ont un bouton Copier juste à côté.
- Tutoriel : missions avec les portraits des boss ; avant chaque mission, des explications illustrées des nouvelles notions (parties d'une carte, combat, mana, sorts, cri de guerre, provocation, charge, râle d'agonie, pouvoir héroïque, gel, armes).
- Collection et decks sur un seul écran : toutes les cartes à gauche avec onglets de classe, filtres par type, coût, rareté et recherche ; les decks à droite avec copier, exporter et supprimer ; un deck s'édite au même endroit.

### Corrigé
- Jeu en ligne : un relais TURN pour les réseaux sans chemin direct ; l'invité attend jusqu'à 4 minutes la réponse de l'hôte et renouvelle les candidats de connexion tout ce temps (avant, le navigateur abandonnait après quelques secondes).

## [0.15.3] - 2026-10-11

### Ajouté
- L'écran de chargement affiche la version du jeu.

## [0.15.2] - 2026-10-11

### Modifié
- Les emblèmes de classe sont simples et plats ; l'épée de la pierre d'attaque est plus courte, pointe en haut à droite, la poignée visible en bas à gauche ; l'éclair sous le portrait est deux fois plus petit ; la fiole de poison est verte, plus petite et immobile.
- Silence : des rubans roses lumineux s'enroulent autour du portrait.
- Râle d'agonie : le crâne grandit hors du serviteur et s'élève.
- Un serviteur avec cri de guerre prend d'abord sa place, puis la flèche vers la cible part de lui ; le clic droit ou la flèche ramenée dans la main annule, la carte revient en main.

### Corrigé
- Les étincelles de dégâts des sorts s'arrêtaient parfois.

## [0.15.1] - 2026-10-11

### Modifié
- Les pierres de mana, de vie, d'attaque, d'armure et de durabilité sont plus petites, au centre uni pour mieux lire les nombres ; les symboles sous le portrait sont plus petits.

## [0.15.0] - 2026-10-11

### Ajouté
- Images d'interface peintes : cristal de mana, goutte de vie, pierre d'attaque avec épée, boucliers d'armure et de durabilité, bouclier de Provocation, crâne et os, fiole de poison, éclair, emblèmes de classe, une image pour la fatigue.
- Les serviteurs venimeux (Cobra impérial, Assassin patient) portent une fiole de poison.
- Une fenêtre de mot-clé pour Accès de rage.
- La carte d'un serviteur réduit au silence montre son texte barré d'une croix rouge au survol.
- La surcharge se voit tout de suite : des cadenas orange au-dessus des cristaux pour le tour suivant ; un cristal bloqué montre un cadenas au lieu d'une croix.
- Une carte créée par une carte sur la table (Archimage Antonidas, Ysera) vole de celle-ci vers la main.

### Modifié
- Les lueurs (jouable, sélectionné, cible) sont toujours à l'extérieur de tous les effets d'une carte.
- Furie des vents : des rafales sur une orbite inclinée, derrière et devant la carte.
- Camouflage : une brume à travers laquelle l'image se devine ; Gelé : une couche de givre et un bord glacé.
- Les secrets sur le portrait du héros sont ronds : violets pour le mage, verts pour le chasseur, jaunes pour le paladin.
- Les pierres de rareté sont rondes, avec une ombre et un reflet.
- Le dragon d'un serviteur légendaire ne couvre que le haut de l'ovale.

## [0.14.1] - 2026-10-11

### Modifié
- Le dragon d'un serviteur légendaire sur la table s'enroule autour de l'ovale du portrait.

### Corrigé
- Dans le navigateur, le premier Cmd/Ctrl+V ne collait rien au lieu du code copié (code d'un ami, import de deck).
- Jeu en ligne : le temps où un onglet était caché n'interrompt plus l'attente de la connexion.
- Une carte en main peut être prise en cliquant sous la carte levée, là où elle était.
- Les fenêtres de mots-clés réapparaissent au survol d'une carte en main.

## [0.14.0] - 2026-10-11

### Ajouté
- 10 decks classiques prêts dans le menu des decks : Control Warrior, Midrange Shaman, Midrange Druid, Control Priest, Miracle Rogue, Midrange Paladin, Handlock, Freeze Mage, Midrange Hunter, Zoolock. Les joueurs qui ont des decks enregistrés les reçoivent une fois.

## [0.13.0] - 2026-10-11

### Ajouté
- Mulligan : les cartes remplacées volent vers le deck, les nouvelles prennent leur place, la pièce arrive en tournant dans une lueur dorée, puis toute la main descend. Les cartes à remplacer portent un sceau rouge avec une croix blanche.
- Fatigue : une carte sombre avec un crâne et ses dégâts vole du deck vide vers le héros.
- Une carte brûlée (main pleine) s'affiche puis part en flammes.
- Survoler un deck montre aussi le nombre de cartes en main de ce joueur.

### Modifié
- Le mana que coûterait la carte survolée pulse nettement, s'il y en a assez.
- La lueur des cartes et boutons jouables est plus étroite et plus vive au bord.

## [0.12.2] - 2026-10-11

### Modifié
- Les cartes jouables, les serviteurs, le pouvoir héroïque et le bouton « Fin du tour » ont une douce lueur pulsante au lieu d'un contour.

## [0.12.1] - 2026-10-11

### Ajouté
- Survoler une carte en main fait clignoter les cristaux de mana qu'elle coûterait, si elle peut être jouée.

## [0.12.0] - 2026-10-11

### Ajouté
- Effets sur la table : sorts, cris de guerre, râles d'agonie et effets de début et de fin de tour envoient des projectiles de leur source vers chaque cible. À l'impact, chaque serviteur et héros montre ce qui lui arrive : une explosion pour les dégâts, des étincelles pour les soins, des flèches pour un bonus ou un malus, un éclair pour un nouveau mot-clé, de la glace, un anneau de silence, de la fumée de transformation, un portail d'invocation, un crâne de râle d'agonie, un éclat de cri de guerre, un tourbillon de prise de contrôle, un bouclier d'armure.
- Les nombres qui changent sur les cartes grossissent un instant avec leur pierre.
- La race d'une carte (Bête, Démon, Dragon, Murloc, Méca, Totem, Pirate, Mort-vivant) sur une plaque en bas de la carte.
- Un serviteur insensible brille en blanc, entouré d'étincelles qui tournent.

### Modifié
- Le bouclier de Provocation suit le contour du portrait.
- « À vous de jouer » apparaît après les effets de fin de tour.

## [0.11.0] - 2026-10-11

### Ajouté
- Six dos de carte au choix dans les paramètres : Classique, Horde, Druide, Arcanes, Or, Nuit.
- Labo des effets dans la table de débogage : n'importe quelle carte sur la table et en main avec ses petites fenêtres ; mots-clés, bonus, malus, auras, dégâts, silence, sommeil, changements de coût et lueurs s'activent et se désactivent dans chacune des 8 langues.

### Modifié
- La table change au moment de l'impact : nombres, boucliers et morts apparaissent quand l'attaquant touche sa cible ou que le projectile du sort arrive, pas avant. Un serviteur qui meurt disparaît avec ses derniers nombres.

### Corrigé
- Dans la version web, un rectangle blanc remplaçait le dragon au-dessus du titre du menu.
- Les cartes de la page du jeu sont dessinées par le jeu lui-même et ressemblent à celles du jeu.

## [0.10.0] - 2026-10-11

### Ajouté
- Chaque carte a maintenant sa propre image générée.
- Le texte des cartes est mis en page à la main pour chaque carte dans chaque langue : les lignes, la taille de police et la position. Une vérification garantit qu'aucun texte ne dépasse du cadre ni ne touche les pierres ; les lignes sont équilibrées, les nombres restent avec leur mot, les mots-clés ne sont pas coupés.
- Labo des cartes (dans la table de débogage) : une carte dans les 8 langues à la fois, avec ses cadres et la liste des problèmes ; tailles, position et lignes se modifient et s'enregistrent.
- Les serviteurs montrent leurs changements dans de petites fenêtres : bonus avec la carte qui les a donnés, auras, valeurs fixées, mots-clés gagnés, Gelé, Réduit au silence. Fenêtres de mots-clés aussi dans la collection et la création de deck.
- Cartes légendaires : une frise de dragon dorée et droite le long du bord supérieur de la carte.
- L'écran de chargement à l'image du menu actuel.

### Modifié
- L'épée derrière la pierre d'attaque dépasse en haut à gauche, hors du bord de la carte, loin du texte.
- Meilleur contraste des nombres sur les cartes, surtout pour les valeurs augmentées et blessées.

### Corrigé
- Le texte français de certaines cartes affichait « |4(point,points) » au lieu de « point » ou « points ».
- Sur la page du jeu, la dernière lettre du titre n'est plus coupée.

## [0.9.0] - 2026-10-12

### Ajouté
- Menu principal : un fond de taverne généré avec un lent zoom, des étincelles volantes, un titre doré vectoriel avec un dragon et un reflet qui défile, les boutons apparaissent l'un après l'autre.
- Fonds générés : la partie se joue sur un plateau de pierre posé sur une table de taverne, le choix du deck et la collection se trouvent dans une bibliothèque de taverne, les autres écrans dans une taverne assombrie.
- Police Alegreya pour l'interface (latin, cyrillique, grec) et boutons en bois dans le style de la taverne, aux coins arrondis et au cadre doré ; champs de saisie arrondis, curseurs dorés.
- Les textes des cartes tiennent toujours dans le cadre : la taille de la police est ajustée par mesure pour chaque carte et chaque langue. Mots-clés en gras.
- Encadrés d'explication des mots-clés à côté de la carte agrandie.
- Une épée derrière la pierre d'attaque, un petit dragon généré sur les cartes légendaires.
- Le pouvoir héroïque se retourne après utilisation ; le bouton « Fin du tour » brille en vert quand il ne reste plus de coups à jouer.
- Filtre de rareté dans la collection et lors de la construction du deck.
- Listes de decks comme dans l'original : une bande avec le portrait du héros derrière le nom du deck, une bande avec l'illustration de la carte dans la liste des cartes du deck, le coût sur un cristal, le remplissage du deck sous forme de barre.
- Le journal des modifications s'ouvre dans la langue du jeu.
- Le jeu peut être installé comme une application (PWA) et joué hors ligne après le premier chargement.
- Sur la page du jeu, les captures d'écran sont en anglais.

### Corrigé
- Les intentions répétées ou trop fréquentes de l'adversaire ne chargent plus le plateau ; la carte contextuelle de l'historique n'est plus recréée à chaque mouvement de la souris ; la confirmation du mulligan cède devant le minuteur et la perte de connexion ; une carte déplacée reste au-dessus du plateau.

## [0.8.1] - 2026-10-11

### Corrigé (après relecture)
- En partie en ligne, le minuteur pouvait terminer lui-même le nouveau tour pendant que l'animation du tour de l'adversaire se jouait encore.
- Le clic droit pendant le glisser-déposer d'une carte l'annule sans erreur.
- Les cartes de la main ne sont plus dessinées par-dessus les paramètres, les menus, le mulligan et l'écran de fin de partie.
- Un serviteur renvoyé en main ou transformé change sur place, au lieu de « mourir » avec une nouvelle carte du deck.

## [0.8.0] - 2026-10-11

### Ajouté
- Un plateau fidèle à l'original : serviteurs ovales avec pierre d'attaque et goutte de vie, bouclier de pierre pour la provocation, dragon doré au-dessus des légendaires, cadres de cartes avec ruban de nom et parchemin, portraits de héros en arche avec l'emblème de la classe.
- Effets animés sur le plateau : furie des vents, bouclier divin, camouflage, gel, sommeil, déclencheurs, râle d'agonie, auras, enrager, dégâts de sorts, silence.
- Glisser-déposer des cartes : la carte suit le curseur, les serviteurs s'écartent pour faire place à l'insertion, flèches courbes pour les sorts, les attaques et le pouvoir héroïque. La sélection par clics fonctionne aussi.
- Animations : pioche depuis le deck, jeu d'une carte (la carte de l'adversaire se retourne au milieu), vol des sorts, attaque des serviteurs et du héros, pouvoir héroïque, mort, retour en main, mulligan, révélation d'un secret, bannière « À vous de jouer », répliques avec un héros qui « parle ». Le bot attend la fin des animations.
- Main en éventail : la carte sous le curseur se soulève et grossit.
- Deck près du héros : l'épaisseur dépend du nombre de cartes, le nombre exact s'affiche au survol.
- Menu en forme d'engrenage en haut à droite : historique, suivi du deck, paramètres, abandonner. Les émotes se font par clic droit sur son héros, « Ignorer » sur le héros de l'adversaire.
- Bande d'historique à gauche : images des cartes jouées, la carte s'affiche au survol, l'historique texte s'ouvre d'un clic.
- En partie en ligne, on voit où regarde l'adversaire : carte soulevée dans sa main, sa flèche rouge, serviteur surligné.
- Images des cartes : illustrations générées (Codex local), art original (en jeu local uniquement) et vos propres jeux d'images, n'importe quel dossier dans `art/` ; sélection dans les paramètres. Quand il n'y a pas d'image, un visuel dessiné, unique pour chaque carte.
- Réglage de la vitesse des animations : de normale à 4 fois plus rapide.
- Deck de base pour chaque héros au premier lancement.
- Icônes de classe dans la collection, le choix du héros et de l'adversaire ; les filtres de coût sont des cristaux de mana.
- Page du jeu en 8 langues, avec images de cartes, portraits de héros, main en éventail, étincelles et compteurs.

### Modifié
- Nouvelle musique dans l'esprit de la taverne : luth et harpe pincés, flûte, nappe, basse, tambourin et shaker, écho et réverbération. Menu : valse paisible ; en combat, trois morceaux différents de 60 à 90 secondes. Chaque match commence par un morceau différent du précédent, et le suivant joue à la fin du morceau.
- Cristaux de mana au lieu du texte « Mana 3/5 ».

## [0.7.0] - 2026-10-11

### Ajouté
- Page du jeu sur GitHub Pages : https://pycz2.github.io/classichs/ — bandeau animé, fonctionnalités, galerie de captures d'écran, russe et anglais ; le jeu se lance directement sur la page.
- `README.md` avec captures d'écran, fonctionnalités, compilation et structure du projet.
- `tools/build_site.sh` : compilation du site et publication dans la branche `gh-pages`.

### Modifié
- L'exemple sur la table de débogage est une position de vitrine : secret, arme, provocation, serviteurs légendaires, main pleine.
- Les répliques russes du boss de la première mission utilisent le nom officiel « Дробитель » (Lardeur).

### Corrigé
- Les caractères absents de la police s'affichaient sous forme de carrés : les icônes de serviteurs (râle d'agonie, déclencheur, silence) sont désormais vectorielles, la flèche est en ASCII. Un test vérifie que la police contient chaque caractère de l'interface et des traductions.

## [0.6.0] - 2026-10-11

### Ajouté
- Interface en 8 langues : English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski. La langue par défaut est celle du système ; le changement de langue dans les paramètres est immédiat, sans redémarrage.
- Écran des paramètres (depuis le menu et depuis un match) : langue, volume de la musique, des sons et de la voix, doublage, tremblement de l'écran, plein écran, nom du joueur.
- Visuel vectoriel pour chaque carte, héros et pouvoir héroïque : motif selon le nom, la race, le type et la classe (feu, glace, yéti, mouton, murloc, arme, etc.).
- Sons des événements du plateau et deux mélodies (menu et combat) ; tous les sons sont synthétisés, sans fichiers externes.
- Doublage avec la voix du système dans la langue de l'interface : noms des serviteurs légendaires et des nouveaux héros, émotes, répliques des boss du tutoriel.
- Journal des modifications : un clic sur la version dans le coin du menu ouvre tout l'historique des modifications du jeu.
- Suivi du deck en match : son propre deck, cartes restantes avec la probabilité de piocher chacune ensuite, cartes jouées par l'adversaire. Chaque vue peut être masquée ; le choix est mémorisé.
- Minuteur de tour en partie en ligne : 75 secondes, la mèche brûle durant les 15 dernières secondes ; quand le temps est écoulé, le tour se termine tout seul.

### Modifié
- L'historique des tours marque le début d'un tour selon l'événement et non selon le texte ; le panneau d'historique ne saute plus en bas pendant que le joueur lit d'anciennes entrées.
- Les causes de désynchronisation et le nom de joueur par défaut sont traduits.

### Corrigé
- Le bouton « Abandonner » ne devenait pas « Menu » après la fin de la partie.

### Corrigé (après relecture)
- L'historique des tours affiche les nouveaux tours après son ouverture.
- Le changement de langue en match change aussi les titres du suivi du deck et de l'historique, le nom du bot et les fenêtres ouvertes.
- Les textes de cartes longs ne dépassent plus du cadre.

## [0.5.0] - 2026-10-11

### Ajouté
- Tutoriel : six missions avec Jaina, comme dans l'original — Lardeur, Milhouse Tempête-de-Mana, Chroniqueur Cho, Roi Mukla, Hemet Nesingwary, Illidan Hurlorage.
- Conseils étape par étape, répliques des boss, règles des premières missions (impossible de perdre, impossible de finir son tour avec du mana ou une attaque inutilisés), le pouvoir héroïque se débloque à la cinquième mission.
- Cartes des boss du tutoriel : Lardeur TOUT CASSER !, Tonneau, Piétinement, Volonté de Mukla, Transcendance, Flammes d'Azzinoth, Explosion de flammes et autres.
- Écran de récompense après la victoire ; la progression du tutoriel est sauvegardée, les missions terminées peuvent être rejouées.

## [0.4.0] - 2026-10-11

### Ajouté
- Partie en ligne dans le navigateur sans serveur dédié : WebRTC directement entre navigateurs, STUN public de Google. L'hôte crée un code d'invitation, l'invité répond avec un code de réponse ; les codes se transmettent par n'importe quelle messagerie.
- Synchronisation du match : les deux côtés vérifient l'état de la partie après chaque tour ; en cas de divergence, de mauvaise version du jeu ou de coupure de connexion, un message clair s'affiche.
- Nom du joueur (visible de l'adversaire), 6 émotes et un bouton « ignorer l'adversaire ».

### Corrigé (après relecture)
- En partie en ligne, les deux joueurs choisissent leur mulligan en même temps.
- Connexion plus fiable entre réseaux différents : le jeu attend que le navigateur trouve l'adresse externe ; un délai de connexion avec une indication est prévu.
- Messages clairs : « l'adversaire est parti », « autre version du jeu », « données de cartes différentes », « désynchronisation ».
- Les émotes ne peuvent pas être envoyées plus d'une fois toutes les 1,5 secondes ; « ignorer » masque immédiatement l'émote affichée.

## [0.3.0] - 2026-10-11

### Ajouté
- Collection : les 382 cartes, pages de 8 cartes, onglets de classes, filtre par coût, recherche, carte agrandie au survol.
- Decks : nombre illimité, création, modification, copie, suppression ; règles de Hearthstone (30 cartes, 2 exemplaires, 1 légendaire, uniquement sa classe et les neutres).
- Les decks sont enregistrés dans le navigateur et subsistent après un redémarrage ; un fichier endommagé n'est pas perdu mais mis de côté dans `decks.bad.json`.
- Codes de decks Hearthstone : export au format Classic ; import des codes des formats Classic, Standard et Libre, y compris les anciens decks de 2014-2016 avec les cartes d'origine, et du texte copié depuis le client.
- Entraînement : choix de son deck ; un deck incomplet ne peut pas être lancé.

### Corrigé (après relecture)
- L'erreur d'import d'un code s'affiche dans la fenêtre d'import.
- Un deck contenant une carte disparue s'ouvre et se modifie ; le joueur est informé si le fichier de decks était endommagé (une copie est conservée).
- Les codes de decks avec d'autres apparences de héros (Magni, Medivh, etc.) et les codes tirés d'un texte avec un titre sur la première ligne sont importés.
- Le deck est enregistré après chaque modification, et pas seulement avec le bouton « Done ».

## [0.2.0] - 2026-10-11

### Ajouté
- Menu principal, choix de la classe pour l'entraînement, decks de base des neuf classes.
- Plateau de jeu : héros, pouvoirs héroïques, armes, secrets, plateaux, mains, mana ; mulligan, Choix multiple, choix de Pistage, écran de fin de partie.
- Contrôle à la souris : carte → option → emplacement sur le plateau → cible ; attaque ; pouvoir héroïque ; infobulle avec carte agrandie.
- Effets simples : nombres flottants de dégâts et de soins, ombre du serviteur mort, tremblement de l'écran en cas de gros dégâts.
- Bot d'entraînement : essaie des actions sur une copie de la partie et choisit la meilleure.
- Historique des tours pendant le match : tous les tours depuis le début, sans limite de longueur ; les cartes piochées par l'adversaire sont masquées.
- Table de débogage : scénario en JSON, recherche d'une carte et ajout en main, sur le plateau ou dans le deck ; partie contre le bot ou pour les deux camps ; bouton « Position → JSON ».

### Corrigé (après relecture)
- On peut placer un serviteur entre d'autres en cliquant sur le serviteur voisin.
- L'historique ne montre pas à l'adversaire les cartes défaussées par Pistage.
- La table de débogage signale les types de champs erronés du scénario et ne lance pas un match cassé.
- L'abandon d'un match demande une confirmation.
- Le bot réfléchit plus vite dans les grandes positions.

### Corrigé
- Un secret est considéré comme un sort : Wyrm de mana, Antonidas, Pyromancien, Commissaire-priseur, Enseignante pourpre et Accro au mana le voient ; Contresort annule le secret.
- Folie de l'ombre : le serviteur volé peut attaquer même s'il a attaqué au tour précédent de son propriétaire.
- Pistage ne défausse pas les cartes que le joueur n'a pas vues.
- Mulligan : le résultat ne dépend pas de l'ordre dans lequel les joueurs ont confirmé leur choix (important pour la partie en ligne).
- On peut abandonner à tout moment, y compris pendant le tour de l'adversaire et pendant le mulligan.
- Les scénarios conservent le coût des cartes en main, l'état du héros et le compteur de serviteurs joués ; une erreur dans un scénario donne un message et non un plantage.
- Rejeton de Lumière ne dépend pas de l'ordre des auras ; Dissimuler ne retire pas la Discrétion propre au serviteur ; Piège à serpents ne se déclenche pas quand le plateau est plein.
- Une action incorrecte (par exemple venant du réseau) est rejetée sans modifier l'état.

## [0.1.0] - 2026-10-11

### Ajouté
- Squelette du projet Godot 4.7 et lanceur de tests.
- Données de 382 cartes collectionnables du format Classic (juin 2014), des jetons et des cartes du tutoriel en 14 langues.
- Moteur : début de match, mulligan, La pièce, tour, mana, Surcharge, Fatigue, brûlure de cartes, dégel de Gelé.
- Moteur : historique complet du match (`history`) — chaque action et tous ses événements depuis le début du match.
- Moteur : jeu des cartes, Cri de guerre, Combo, Choix multiple, secrets, armes, attaques, Provocation, Camouflage, Furie des vents, pouvoir héroïque, liste des actions légales.
- Moteur : scénarios — construction de n'importe quelle position à partir de JSON et sauvegarde de la position actuelle en JSON (base de la table de débogage).
- Cartes : pouvoirs héroïques des 9 classes, FEU D'ENFER !, Pointe mentale, Briser l'esprit, La pièce.
- Cartes : neutres Basic (43).
- Cartes : neutres Classic COMMON (40).
- Cartes : neutres Classic RARE (36).
- Cartes : neutres Classic EPIC (11).
- Cartes : neutres légendaires, de récompense et promo (27) et leurs jetons : Banane, cartes Dream, Power Chord, inventions de Gelbin, Totem de soins.
- Cartes : Druide (25) et variantes de Choix multiple.
- Cartes : Chasseur (25), secrets de chasseur, Pistage.
- Cartes : Mage (25), secrets de mage.
- Cartes : Paladin (25), secrets de paladin.
- Cartes : Prêtre (25).
- Cartes : Voleur (25), Combo.
- Cartes : Chaman (25), Surcharge.
- Cartes : Démoniste (25), Seigneur Jaraxxus.
- Cartes : Guerrier (25). Les 382 cartes collectionnables du format Classic sont implémentées.
- Contrôle d'exhaustivité : chaque carte avec un effet a un hook ; 1000 matchs aléatoires sans erreur ; le moteur fonctionne dans la build web, le hash correspond à la version native.
