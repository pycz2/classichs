# Änderungsprotokoll

Format: [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/). Versionen: [SemVer](https://semver.org/lang/ru/).

## [Unreleased]

## [0.81.0] - 2026-12-11

### Hinzugefügt
- Die Nische eines leeren Decks glüht: gleichmäßiges orangefarbenes Magma unter leichtem Dunst, ein heller, zitternder Rand und ein weiches Licht, das aus der Nische kommt. Das Feuer flammt langsam auf, wenn die letzte Karte gezogen wird, und erlischt, wenn eine Karte ins Deck zurückkommt.
- Das Animationstempo in den Einstellungen lässt sich jetzt auch verlangsamen: 0,75x, 0,5x oder 0,25x.

### Geändert
- Die Decks liegen wie im Original in ihren Nischen am rechten Rand des Spielfelds, in Perspektive, und die Karten haben abgerundete Ecken.
- Eine gezogene Karte kommt mit dem Rücken zu dir aus der Nische, richtet sich darüber auf und fliegt erst dann los: deine dreht dir unterwegs die Vorderseite zu, die des Gegners fliegt mit dem Rücken nach oben zu ihm. Eine Karte, die ins Deck geht, macht dasselbe rückwärts, und auch die Erschöpfungskarte kommt aus der leeren Nische.
- Die Lunte des Zuges ist ein gemaltes Seil mit Schatten: Sie kommt unter „Zug beenden“ hervor und brennt darauf zu, mit glühender Glut, einer kleinen Flamme, Funken, Rauch und Asche. Erreicht das Feuer den Knopf, knallt es, der Knopf dreht sich auf den Zug des Gegners, und das Spielfeld wackelt, mit ihm die Schadenskleckse, aufsteigenden Zahlen und fliegenden Karten.
- Das Klassenwappen unter dem Heldenporträt sitzt in einem runden Medaillon in der Farbe der Klasse.
- „Zug beenden“, die Uhr und die Decks sind nach oben gerückt, sodass die Mitte des Knopfes auf der Linie der Lunte liegt. Die beiden Manaleisten stehen genau untereinander, und Heldenfähigkeit und Waffe des Gegners sitzen etwas tiefer.
- Der Hinweis am Deck zeigt die Karten im Deck und auf der Hand als zwei kleine Symbole mit Zahlen statt mit Worten. Er erscheint schneller: 0,2 Sekunden, nachdem du auf das Deck zeigst.
- Die Kartenrücken „Arkan“, „Gold“ und „Nacht“ sind jetzt gemalt wie die anderen sechs: ein Stern in einem Ring auf Violett, eine Sonne auf Gold, eine Mondsichel mit Sternen auf Tiefblau.
- Die Manakristalle im Match sind jetzt Bilder im Stil der Spielsymbole: sechseckige blaue Edelsteine in Bronzefassung. Voll, verbraucht, noch nicht erhalten, durch Überladung gesperrt, vorübergehend (von der Münze) und gleich verbraucht von der Karte unter dem Zeiger sehen jeweils anders aus. Über den Kristallen, die Überladung im nächsten Zug sperrt, hängt ein kleines Schloss, und die Manazahl daneben bleibt wie bisher.
- Die Bot-Stufen sind neu in Bronze gezeichnet: ein Medaillon in der Farbe der Stufe mit einem, zwei, drei oder vier Schwertern und ebenso vielen Edelsteinen darunter. Dieselben Bilder sitzen jetzt auf den Stufenknöpfen im Fenster „Bots hinzufügen“ eines Turniers, mit der Beschriftung „Stufe“ mittig darüber. Im Training steht der Titel „Bot-Stärke“ ebenfalls mittig über den Stufenknöpfen.
- Die Turnierliste und der Kopf eines Turniers zeigen das neue Turniersymbol statt des alten Pokals.
- Der Mauszeiger des Spiels ist neu im selben Bronzestil gezeichnet: ein dunkler Pfeil mit Bronzerand, bernsteinfarben über Knöpfen und mit einer Karte, während du eine hältst, ein bronzenes Fadenkreuz mit grünem Punkt und ein rotes Verbotszeichen. Pfeilspitze und Mitte des Fadenkreuzes zeigen auf dieselbe Stelle wie bisher, und der Schalter „System-Mauszeiger“ funktioniert wie zuvor.

### Behoben
- Emojis erscheinen jetzt überall im Turnier-Chat und in Privatnachrichten. In der Browserversion waren sie kleine Kästchen: Ein Spiel im Browser hat keine Systemschriften, und die Schrift des Spiels hatte keine Emojis. Das Spiel bringt jetzt eine eigene farbige Emoji-Schrift mit, sodass Emojis im Browser und in der App gleich aussehen.
- In der Browserversion landen Emojis aus der Systemauswahl (Ctrl+Cmd+Leertaste auf dem Mac) jetzt in der Nachrichtenzeile. Vorher ging das gewählte Emoji verloren.

## [0.80.0] - 2026-12-10

### Geändert
- Alle Symbole der Oberfläche sind neu gezeichnet, in einem Stil: graviertes altes Bronze mit Licht von links oben, viele mit einem farbigen Detail (rotes, blaues oder grünes Email, ein Edelstein oder ein Wachssiegel). Die Menüknöpfe, Modus-Reiter, Sammlungsfilter, Klassenwappen, Rangsterne, Wiederholungsknöpfe und Turniersymbole haben die neuen Bilder.

## [0.79.0] - 2026-12-10

### Hinzugefügt
- Deckcodes heutiger Seiten lassen sich jetzt importieren: Das Spiel erkennt alte Karten auch an den Nummern ihrer späteren Neuauflagen (das Kernset von 2021 und andere). Fehlt eine Karte in der gewählten Spielversion, nennt die Meldung sie beim Namen.
- Der Export eines Decks kopiert neben dem Code auch die Deckliste in der Sprache des Spiels, wie im Original: Name des Decks, Klasse, Format, Version und eine Zeile pro Karte. Der Import liest solchen Text.
- Im Training wählst du das Deck des Bots: das Basisdeck, ein zufälliges fertiges Deck seiner Klasse oder einer beliebigen Klasse oder ein bestimmtes fertiges Deck. In Standard nimmt der Bot nur Standard-Decks, und die Wahl bleibt gespeichert.
- Dein Kartenrücken liegt jetzt auf dem Server, einer pro Konto; ohne Server gilt der Kartenrücken aus den Einstellungen des Geräts. Im Match sehen Gegner und Zuschauer deine Karten mit deinem Rücken und die Karten des Gegners mit seinem. In den Einstellungen ist der Kartenrücken ein Bild mit seinem Namen im Hinweis, und ein Klick öffnet ein Fenster mit allen Kartenrücken dieser Version.
- Ein Deck kann einen eigenen Kartenrücken und ein eigenes Heldenporträt haben, einzustellen über den Knopf neben dem Decknamen. Porträts (Medivh, Magni und andere) lassen sich pro Klasse wählen, wenn das Spiel ihre Bilder hat. Ein Deck ohne eigene Wahl nimmt deine üblichen.
- Das Spiel hat einen eigenen Mauszeiger, einen dunklen Pfeil mit goldenem Rand. Über einem Knopf oder einer Karte auf der Hand wird er bernsteinfarben, bei der Zielwahl zu einem goldenen Ring und über einem ungültigen Ziel zu einem roten, durchgestrichenen Kreis. Der Schalter „System-Mauszeiger“ in den Einstellungen bringt den gewohnten zurück.
- Jeder Treffer zeigt einen Klecks mit der Zahl auf dem verletzten Diener oder Helden. Alle Treffer eines Schritts erscheinen zugleich, ein Treffer auf Gottesschild zeigt 0, und ein Held mit Rüstung zeigt eine Zahl für den ganzen Schlag. Heilung zeigt ein grünes Aufleuchten mit „+N“.
- Die Musik eines legendären Dieners spielt auch, wenn er aus dem Deck kommt (Käpt'n Glubschauge nach einem Piraten, Diener mit Rekrutieren). Kopien und Spielsteine spielen sie nicht.
- Ein Medienpaket kann sich je nach Spielversion unterscheiden, sodass jede Version klingt wie damals: Käpt'n Glubschauges alter Spruch vor seiner Abschwächung, Herrin der Schmerzen und Sukkubus vor der Überarbeitung 2019, die alten und neuen Sprüche von Lehrensucher Cho und der Geheimnisbewahrerin. Die Neulingsränge 50–26, die Ränge 25–1 und Legende zeigen ihre echten Medaillen, wenn das Medienpaket sie hat.

### Geändert
- Die Decks stehen wie im Original am rechten Rand des Spielfelds in Nischen des Rahmens: das des Gegners über „Zug beenden“, deines darunter. Die ganze Karte ist zu sehen, mit dem Rücken zu dir, und ein Streifen rechts zeigt die Dicke des Decks und wird beim Ziehen schmaler.
- Ein Diener mit Kampfschrei, den du ablegst und dann auf ein Ziel richtest, steht von Anfang an auf seinem Platz, und der Kampfschrei geht von dort aus. Früher bewegte er sich zur Hand zurück, während der Kampfschrei wirkte.
- Auf dem Handy haben die Decks in „Meine Decks“ keine kleinen Knöpfe mehr. Ein Tipp auf ein Deck öffnet darunter große Knöpfe „Bearbeiten“, „Kopieren“, „Code exportieren“ und „Löschen“.
- Der Bot gibt nicht mehr auf, wenn er sieht, dass er im nächsten Zug verliert. Er spielt seinen Zug zu Ende mit Spott, Heilung, Rüstung, dem Entfernen von Bedrohungen und eigenen Angriffen und wählt den Weg, mit dem er am längsten durchhält. So spielen alle Stufen.
- Im Netzwerkspiel sehen beide Spieler dasselbe Spielfeld, ebenso die Zuschauer und die Wiederholung des Spiels.
- Freundschaftsspiele laufen innerhalb der Spielversionen: Ist dein Freund in einer anderen Version, schlägt das Spiel vor, dorthin zu wechseln. Wer einlädt, wählt den Modus (Standard oder Wild), und die Decks werden dafür gewählt.
- Symbole sind auf jedem Bildschirm scharf: auf Retina, in einem großen Fenster, auf 4K und im Browser. Vorher wurden sie gestreckt und wirkten verschwommen.
- Das Spiel passt Name, Text und Volk jeder Karte an die Größe an, die die Karte auf dem Bildschirm hat: auf der Hand, in der Sammlung, vergrößert. Die Schrift ist in allen Sprachen größer, die Zeilen sind etwa gleich lang, und der Text hält Abstand zu den Edelsteinen.
- Das Bild einer Karte lässt sich jetzt getrennt für den Matchverlauf, die Decklisten, das runde Spielerbild und die Bestenliste zuschneiden. Die Fensterauswahl des Studios hat diese Fenster.

### Behoben
- Ein Effekt verursacht jetzt erst seinen ganzen Schaden, bevor etwas stirbt. In Spielversionen vor Juni 2015 tötete Prankenhieb einen Erntegolem und traf dann den Beschädigten Golem, den dieser hinterließ; jetzt überlebt dieser Golem. Explosivschuss in diesen Versionen, Dunkeleisenschleicher und Elementare Zerstörung wirken genauso.
- Mit Kristallschmied Kangor auf dem Feld zeigen Zauber- und Heldenfähigkeitstexte die verdoppelte Heilung.
- Die Schatten von Dienern, Helden, Heldenfähigkeit und Waffe liegen näher an ihnen, und der Angriffswert einer Karte löst sich nicht mehr vom Schwert dahinter, wenn die Karte kippt. Die Ränder der Hinweise zu Schlüsselwörtern werden nicht mehr abgeschnitten. Karten, die beim Ziehen gewirkt werden, und Karten, die ohne Ziehen aus dem Deck auf die Hand kommen, senken die Deckzahl in ihrem eigenen Moment.
- Heldenporträts in der Deckliste verschwinden nicht mehr nach langem Blättern in der Sammlung.
- Turniere in jeder Version außer der voreingestellten sehen jetzt die Decks dieser Version, statt „keine Decks“ zu melden. Botspiele in Turnieren teilen sich die Plätze gerecht, sodass ein kleines Turnier nicht mehr wartet, während ein großes alle Plätze belegt.
- Eine Problemmeldung mit Sprachnachricht friert das Spiel nicht mehr ein: Die Aufnahme wird im Hintergrund vorbereitet, und ein Balken zeigt Vorbereitung und Senden. Die Browserversion nimmt die Sprachnachricht wieder auf.

## [0.78.1] - 2026-12-03

### Hinzugefügt
- Die Suche in der Sammlung und im Deck-Editor findet Karten auch nach Volk und Schlüsselwort. „Murloc“ zeigt zum Beispiel alle Murlocs, „Spott“ alle Karten mit Spott. Die Namen gelten in der Sprache des Spiels und auf Englisch, Groß- und Kleinschreibung und Akzente spielen keine Rolle, und ein Teil des Wortes reicht („murl“, „deathr“).
- In der Arena lässt sich eine Karte aus der Deckliste groß mit ihren Hinweisen ansehen: Zeiger darauf halten oder auf dem Handy den Finger darauf lassen. Das geht in der lokalen Arena und auf einem Server.
- Gottesschild ist jetzt eine sanfte goldene Kuppel über dem Diener; nimmt ein Treffer den Schild, blitzt die Kuppel auf und zerfällt. Immun legt einen silberblauen Ring mit Runen um Diener oder Helden. Ein verletzter Diener mit Wutanfall glüht innen rot, ein Diener mit Aura schickt Lichtwellen über den Tisch, ein schlafender Diener steckt in dunklem Bernstein, und ein Held in Schattengestalt ist in violetten Rauch gehüllt.
- Giftig und Inspiration haben eigene Zeichen. Ein Todesröcheln von einem Zauber (Geist der Ahnen, Seele des Waldes) zeigt jetzt ebenfalls den Schädel.
- Die Kopie einer Echo-Karte auf der Hand ist blass und durchscheinend wie ein Geist. Solange du eine Karte mit Zwillingszauber hältst, steht an ihrem Platz eine durchscheinende Kopie, und die echte Kopie landet genau dort.
- Zeigst du auf die Quest eines Helden, sehen beide Spieler ihren Fortschritt, bei der Quest des Schurken auch die meistgespielten Karten.
- Ein Turnier kann zwei Bans haben; dann bringt jeder zwei Decks mehr mit. Der Würfel neben dem Turniernamen denkt sich einen Namen aus drei zufälligen englischen Wörtern aus, und die Startzeit lässt sich jetzt auch um eine Minute verschieben.

### Geändert
- Ein Wild-Deck ist von gemaltem Efeu umrankt, mit Blätterbüscheln in den Ecken und einem weichen Schatten. So sehen Deckzeilen, der Kopf des Deck-Editors, Vorlagen und die Decks auf einem Server und in Turnieren aus. Ist auf einem Server Standard gewählt, bleiben Wild-Decks sichtbar, aber ausgegraut, und der Hinweis sagt warum.
- Karten haben etwas mehr Tiefe: eine kaum sichtbare Papierstruktur unter dem Text, ein leichtes Stoffgewebe auf der farbigen Fläche, der Name auf einem wie eine Schriftrolle entrollten Band und dünnere, abgeschrägte Rahmen um das Bild und die Karte. Texte und Zahlen lesen sich wie vorher, und ein Match mit Karten auf der Hand läuft sogar etwas schneller.
- Alle Symbole der Oberfläche haben jetzt Tiefe und einen weichen Schatten. Rangsterne sind erhaben, ein leerer Stern sieht aus wie eine eingeschnittene Fassung. Spielmodi (Spielen und Arena, Frei und Gewertet, Standard und Wild) wählst du über Symbole mit Hinweisen, das gewählte hat einen goldenen Rand.
- Karten, die sich jeden Zug auf der Hand verwandeln, zittern nicht mehr, sondern wiegen sich langsam unter einem schwachen Regenbogenschimmer. Mit „Weniger Effekte“ wird alles Neue auf dem Tisch ohne Animation gezeichnet.
- Zauber- und Heldenfähigkeitstexte zeigen Schaden und Heilung so, wie sie wirklich ausfallen, mit Zauberschaden und Prophet Velen, zwischen Sternchen wie im Original.
- Ein Diener, dem du den Angriff befiehlst, die gespielte Karte und die Heldenfähigkeit hören sofort auf zu leuchten, auch in Serverspielen. Ein Diener mit Eifer, der in diesem Zug nur Diener angreifen kann, leuchtet etwas heller grün.
- Das Deck steht gerade in seinem Schlitz und wird mit jeder gezogenen Karte dünner. Kartenhinweise nennen die Erweiterung nicht mehr.

### Behoben
- Lebensentzug und Heiliges Feuer heilen im selben Moment, in dem sie Schaden verursachen. Gestaltwandel, Klaue und Biss geben Angriff und Rüstung gleichzeitig, und der Angriff des Helden erscheint nicht mehr vor dem Effekt.
- Ein Charakter, der in seinem eigenen Zug eingefroren wird, wenn er nicht mehr angreifen konnte, bleibt auch seinen ganzen nächsten Zug eingefroren.
- Der Formatknopf im Deck-Editor zeigt das Format des Decks. Die oberen Symbole im Spielmenü des Servers überdecken die Linie darunter nicht mehr, und fehlt einem Build WebRTC, steht der Grund unter „Spiel per Code“.

## [0.78.0] - 2026-12-03

### Hinzugefügt
- Ein neues Spielmenü, kürzer und in jeder Version gleich: „Spielen“ (Einzelspieler: Training und Tutorial; Mehrspieler: Server, Spiel per Code, Turniere), „Sammlung“, „Bestenliste“, „Wiederholungen“, „Einstellungen“, „Spiel verlassen“. Menüs, Modi, Server, Freunde und Filter haben einen gemeinsamen Satz gezeichneter Symbole, jedes mit einem Hinweis in der Sprache des Spiels.
- Jede Spielversion hat jetzt das Tutorial, mit denselben Karten wie in Klassik. Überall, wo du ein Deck wählst, auch für ein Turnier oder ein Freundschaftsspiel, führt ein Knopf „Sammlung“ zum Bauen oder Importieren eines Decks und wieder zurück. Die Einladung eines Freundes wartet, solange du in der Sammlung bist.
- Ein Deck entsteht jetzt im Format Standard oder Wild und behält es. Ein Wild-Deck hat einen Rahmen aus Ranken und lässt sich in einem Standard-Spiel nicht wählen. Ein Standard-Deck wird mit einem Knopf zum Wild-Deck und nur dann wieder Standard, wenn keine seiner Karten Wild ist.
- Bildschirm der Spielversionen: ein Stern markiert deine Lieblingsversionen, jede Erweiterung hat ihren eigenen Hintergrund, und eine Zeitleiste oben zeigt alle Versionen. Wähle zwei Versionen und drücke „Unterschiede zeigen“, oder blättere im „Verlauf der Änderungen“ durch benachbarte Paare. Die Filter der Änderungen sind Kästchen zum Ankreuzen, mit der fertigen Auswahl „Nur Spieländerungen“.
- Jede Spielversion hat ihre eigene Arena: ein Lauf in einer Version blockiert die Arena einer anderen nicht mehr. Bei der Kartenwahl erscheinen dieselben Hinweise wie in einer Partie, und die gewählte Karte fliegt in die Deckliste.
- Turniere gehören jetzt zu einer Spielversion, und jedes hat einen Modus: Standard, Wild oder Arena. In einem Arena-Turnier bringt niemand ein Deck mit: Spieler und Bots stellen ihre Decks vor Runde 1 nach den Arena-Regeln zusammen. Bots jeder Stufe lassen sich hinzufügen, solange Plätze frei sind.
- Jeder Spieler hat ein Bild, einen von 20 legendären Helden der Klassik (Leeroy, Ragnaros, Ysera und andere). Es erscheint überall, wo ein Spieler gezeigt wird, und in der Freundesleiste lässt es sich ändern. In einem gewerteten Spiel stehen die Ränge beider Spieler neben ihren Namen.
- Unter deinem Kürzel stehen jetzt das Emblem deines Rangs, seine Nummer und echte Sterne, gefüllt und leer. Nach einem gewerteten Spiel zeigt ein großer Bildschirm den gewonnenen oder verlorenen Stern oder den Auf- oder Abstieg im Rang. Während der Gegnersuche dreht sich ein goldenes Portal um deinen Helden, und darunter laufen erfundene lustige Namen, bis die Walze beim Namen des Gegners stehen bleibt.
- Die Freundesliste zeigt, wer online ist und wann die anderen zuletzt online waren. Du kannst auch einem Freund schreiben, der offline ist, er liest die Nachricht bei der nächsten Anmeldung.
- Neue Kartenrücken: sechs allgemeine (Herd, Runen, Drache, Hain, Schmiede, Flut) und einer für jede Erweiterung, jeder mit einem großen geprägten Zeichen auf ruhigem Grund. In den Einstellungen zeigst du auf einen Kartenrücken, um ihn groß zu sehen (am Handy hältst du den Finger darauf).
- Das Spielfeld einer Partie wird zufällig aus den Spielfeldern der Ära dieser Version und aller früheren Ären gewählt. Ebenso die Musik, nie zweimal hintereinander dasselbe Stück.
- Das Bild einer Karte lässt sich eigens für ihre Zeile in der Deckliste zuschneiden und das Bild eines Helden für sein Porträt. Im Studio gibt es dafür eine Fensterauswahl.

### Geändert
- Aus der Rangliste wird die Bestenliste, mit den Reitern „Gewertet“ und „Arena“ und darunter „Standard“ und „Wild“. Legenden stehen als Erste in der einen Liste, und ein Strich zeigt, wo die Legende endet.
- In der Sammlung stehen die Blätterpfeile links und rechts der Karten, und das Blättern läuft von Klasse zu Klasse bis zu den neutralen Karten weiter. Typ, Seltenheit und Set sind Auswahllisten, in denen man mehrere ankreuzen kann.
- Der Turnierbildschirm ist neu gestaltet: Symbole auf Reitern, Knöpfen und bei den Regeln, der Chat rechts in der „Übersicht“ und ein Countdown bis zu jeder Phase. Im Adminbereich lässt sich einstellen, wie viele Bot-Spiele in Turnieren gleichzeitig laufen.
- Die Knöpfe „Freunde“ und „Problem melden“ stehen zusammen unten links auf jedem Bildschirm, in einer Partie steht dein Name darüber. Die Knöpfe des Serverbildschirms, der Lobby und der Freundesleiste sind jetzt Symbole.
- Das Änderungsprotokoll öffnet sich mit den neuesten 10 Versionen, die Knöpfe unten blättern zu älteren. Im Adminbereich öffnet es die Versionsnummer in der Ecke.
- Die Oberfläche hat Tiefe. Knöpfe und Leisten sind von oben beleuchtet, Karten, Diener und das Deck werfen weiche Schatten, über dem Spielfeld hängt eine warme Lampe, und eine Karte unter dem Zeiger dreht sich leicht und fängt einen Lichtschein. Auf schwachen Geräten schaltet „Weniger Effekte“ in den Einstellungen das ab.
- Das Deck steht hochkant in einem Schlitz im Tisch und wird beim Ziehen dünner, eine gezogene Karte steigt aus dem Schlitz. Eine ins Deck gemischte Karte fliegt von ihrem Platz dorthin, und im Deck zerstörte Karten kommen heraus und verbrennen. Der Decktracker zeigt die gemischten Karten, die du kennst, mit einem eigenen Abschnitt für das Deck des Gegners.
- Eine veränderte Karte in der Hand wird kurz größer statt einer grünen Spur, Karten, die sich jeden Zug verwandeln, schimmern, und Zaubersteine zeigen, wie weit es bis zur Aufwertung ist. Ein Diener, der mehrere Diener herbeiruft, stellt sie auf beide Seiten neben sich. Zuschauer sehen beide Hände dort, wo sie in der Partie liegen.

### Behoben
- Das Zeichen für „Giftig“ ist wieder auf Dienern zu sehen. „Zug beenden“ dreht sich nur einmal um, wenn der Gegner seinen Zug beendet, und die Zeichen von Geheimnissen und Quests bleiben über einem neuen Helden.
- Die Musik verstummt nicht mehr nach Sieg oder Niederlage, in der Lobby oder in Turnieren. Der Schalter Standard/Wild im Training bleibt auf dem Bildschirm, die Arena-Knöpfe im Spiel per Code verdecken die Freunde-Ecke nicht mehr, und die Splitter eines zerschmetterten Helden zeigen das Porträt so, wie es auf dem Tisch aussah.

## [0.77.1] - 2026-12-01

### Behoben
- Im Browser lassen sich Spiele und Medienpakete wieder von einem Server laden. Vorher lief der Download durch, aber das Paket wurde nicht installiert: „Das ist kein Spielpaket“ und „Der Download ist beschädigt“.
- Ein gerade hinzugefügter Server öffnet sich sofort: „Öffnen“ führt zur Anmeldung. Vorher tat „Öffnen“ nichts, bis man die Serverliste verließ und zurückkam.
- Im Adminbereich stehen Bilder und Klänge eines Spiels jetzt eingerückt unter diesem Spiel. Hat der Server das Spiel nicht, steht das Paket unten getrennt mit einer Warnung.
- Der Server nimmt Bilder und Klänge erst an, wenn er ihr Spiel hat, und sagt das deutlich. Ein Spiel lässt sich nicht löschen, solange Bilder und Klänge dafür auf dem Server liegen: der Adminbereich nennt sie, sie werden zuerst gelöscht.

## [0.77.0] - 2026-11-30

### Hinzugefügt
- Der Server hat jetzt eine öffentliche Rangliste für jede Spielversion: der Knopf „Rangliste“ im Menü der Version oder in der Lobby. Der Reiter „Gewertet“ zeigt Plätze, Ränge und Sterne, Legendenplätze und eine eigene Liste „Top 100 Legende“. Der Reiter „Arena“ zeigt die durchschnittlichen Siege, den besten Lauf, Läufe mit 12 Siegen und die Zahl der Läufe. Dein Platz steht oben, deine Zeile ist hervorgehoben, die Liste blättert in 50er-Schritten.
- Deinen Kontonamen siehst jetzt nur du. In Freunden, Chats, Partien, Turnieren, Wiederholungen und der Rangliste sehen andere Spieler dein Kürzel. Der Server vergibt es selbst, ändern kannst du es in der Freundesleiste.
- Bilder, Klänge und Musik eines Spiels gibt es jetzt als eigene Medienpakete. Klassik besteht aus dem Spiel selbst (die Regeln jeder Version, unsere Klänge und Musik) und dem Medienpaket „Klassik: Bilder und Musik“ (Kartenbilder, Hintergründe und Spielfelder jeder Erweiterung, freie Musik). Beide liegen dem Spiel bei.
- Ein Medienpaket wird aus einer Datei oder von einem Server installiert. Seine Bilder, Klänge und Musik erscheinen in der Auswahl des Spiels: in der Spielebibliothek und in der Spieleliste eines Servers. Löschst du es, verschwindet sein Aussehen. Ohne Medienpakete zeichnet das Spiel die Karten selbst. Ein Server nimmt und verteilt Medienpakete wie Spiele und zeigt jedes unter seinem Spiel.

### Geändert
- Große Spiele (Klassik mit allen Versionen) frieren den Browser nicht mehr ein: Beim ersten Öffnen von Klassik stand die Seite früher etwa 37 Sekunden still. Versionswahl, Decks, die Vorlagen eines neuen Decks und die erste Deckprüfung öffnen sich jetzt in Sekundenbruchteilen statt in 2–6 Sekunden.
- Auf Desktop und Android wird ein installiertes Spiel einmal im Hintergrund entpackt (der Schritt „Entpacken“ im Installationsfenster, sichtbar auf jedem Bildschirm) und danach aus seinem Ordner gelesen. Die Spieldatei bleibt. Früher installierte Spiele werden beim ersten Start des neuen Clients von selbst entpackt. Auch ein Server entpackt jedes Spiel einmal neben seinem Speicher; heruntergeladen wird weiterhin die Spieldatei.
- „Problem melden“ ist jetzt ein Symbol neben dem Freunde-Knopf. Es ist auf jedem Bildschirm (Menüs, Partie, Zuschauen bei Freunden, Wiederholungen), und der Freunde-Knopf verdeckt es nicht mehr. Die Zahl ungelesener Antworten steht direkt auf dem Symbol.

## [0.76.0] - 2026-11-28

### Geändert
- Das Spiel hat jetzt zwei Spiele: Klassik (jede Version von 2014 bis 2019 in einem Paket) und Neon. Die einzelnen Pakete (Klassik 2014, Naxxramas und die Erweiterungen) sind aus Spiel und Server verschwunden; ihre alten Partien und Decks bleiben in der Datenbank des Servers.
- Klassik öffnet den Bildschirm „Versionen“: die Versionen nach Epochen, jede mit Datum und dem, was sich änderte. „In dieser Version spielen“ öffnet sie als eigenes Spiel mit eigenem Menü, Modi, Arena, Rangliste und Decks; innen gibt es keinen Wechsel zu einer anderen Version — „Spiel verlassen“ führt zurück zur Liste. „Versionen vergleichen“ gibt es dort auch, lokal und auf einem Server.
- Jede Version sieht aus wie ihre Erweiterung: Menü, Sammlung, Spielfeld und die Bildschirme für Sieg, Niederlage und Unentschieden. Jedes Bild, jeder Klang und jede Schrift liegt einmal im Paket.
- Decks gelten je Version; deine alten Klassik-Decks (auf dem Gerät und auf dem Server) werden einmal in die Version vom Mai 2014 kopiert. Ein Turnier entsteht in einer Version und einem Modus. Auf einem Server darf ein Spieler bis zu 1000 Decks statt 100 haben.

## [0.75.0] - 2026-11-26

### Hinzugefügt
- ClassicHS Studio, ein Karteneditor: eine eigene Anwendung für Desktop und Browser. Ein eigenes Spiel beginnen oder eine Kopie eines installierten Pakets öffnen: Namen in 8 Sprachen, Regeln, Bilder, Musik und Klänge des Spiels, Klassen mit Helden und Heldenfähigkeiten, Sets, Seltenheiten, Völker und fertige Decks. Ein Spiel lässt sich mit Bots prüfen, als .cardpack speichern, ins Spiel installieren, auf einen Server hochladen und in einer Partie gegen den Bot ausprobieren. Änderungen speichern sich selbst.
- Karten im Studio: ein Formular mit Werten, Volk, Seltenheit, Klasse (oder mehreren), Set und Schlüsselwörtern, Name und Text in 8 Sprachen mit Hervorhebung, das Bild mit Ausschnitt, eigene Klänge und Sprachzeilen; Karte und Diener auf dem Feld erscheinen sofort, wie das Spiel sie zeichnet.
- Effekte aus Bausteinen „wann, auf wen, was tun“: Kampfschrei, Todesröcheln, Combo, Geheimnisse, Auren, Beginn und Ende des Zuges, Angriff und Schaden, 19 Aktionen (Schaden, Heilung, Ziehen, Beschwören, Buffs, Einfrieren, Verwandeln, Entdecken und mehr). Das Studio schreibt das Lua-Skript und schlägt den Kartentext vor; das Skript lässt sich von Hand ändern.

## [0.74.0] - 2026-11-26

### Hinzugefügt
- Unterserver: Ein Server trägt viele Spielserver, jeder unter seiner Adresse `/s/<Name>` mit eigenen Spielern, Spielen, Ranglisten, Turnieren, Chats, Aufzeichnungen und Einstellungen. Ein Konto gilt für alle Unterserver. Eine Admin-Einladung erstellt einen neuen Unterserver; der Super-Admin legt das Kontingent an Unterservern und die Grenzen fest (Spieler, Pakete, Speicher), der Admin eines Unterservers kann sie nur senken. Die Seite „Server“ des Super-Admins: Liste, Sperren, Verfügbarkeit, Zugang zum Bereich jedes Unterservers, Löschen. Eine gemeinsame Spielebibliothek für alle Unterserver plus die eigenen Spiele jedes einzelnen.
- Rollen und Rechte statt „Admin oder nicht“: Super-Admin, Admin, Moderator, Beobachter und eigene Rollen aus Rechten. Jede Admin-Aktion prüft ihr Recht, die Seite „Rollen“ vergibt sie, das Protokoll zeigt, wer was wann geändert hat.
- Problemmeldungen aus dem Spiel: ein Knopf mit der Zahl ungelesener Antworten, ein Screenshot (bis 10 MB) und eine Sprachnachricht (bis 1 Minute), ohne Netz beim nächsten Login gesendet. „Meine Meldungen“ ist der Verlauf mit dem Admin, offen oder geschlossen. Der Adminbereich hat die Liste mit Ungelesenen, den Verlauf mit Bildern und Stimme, „Gelöst“, „Abgelehnt“, Zusammenführen von Duplikaten, Löschen und Aufräumen alter Meldungen, Export einer oder vieler als zip oder JSON und „Für einen Agenten kopieren“.
- Turnier-Chats: ein gemeinsamer Chat in der Turnierliste und einer pro Turnier, Markierungen „Admin“ und „Ersteller“, eine von einem Moderator gelöschte Nachricht bleibt als „gelöscht von …“, der Chat eines Turniers schließt 10 Minuten nach dessen Ende. Der Adminbereich zeigt die Chats und schreibt darin. Chats und Privatnachrichten werden 2 Wochen aufbewahrt; die Dauer (oder unbegrenzt) legt der Super-Admin fest.

### Geändert
- Eine Serveradresse im Spiel darf einen Pfad haben (`https://server/s/name`).
- Das Training merkt sich Standard oder Wild; Aufzeichnungen behalten das Format; „Versionen vergleichen“ zählt Textauszeichnung nicht mehr als Änderung.
- Der Server zählt den Speicher der Regelsätze (448 MB) statt ihrer Anzahl.

### Behoben
- Segen der Weisheit zieht eine Karte pro Segen, nicht zwei. Naturgewalt lässt sich nicht auf vollem Spielfeld spielen. Frostgram holt den Diener seines letzten Schlags zurück. C'Thun, durch Erlösung oder Wiederbelebung zurückgeholt, bekommt alle Kultistenbuffs.

## [0.73.0] - 2026-11-26

### Hinzugefügt
- Ein neues Spiel, „Hearthstone 2014–2019: alle Versionen“: ein Paket mit allen 58 Versionen des Spiels, vom Start im März 2014 bis Juli 2019. Jede Version hat ihre eigenen Karten, Heldenfähigkeiten und Spielsteine, die Texte jenes Patches in 8 Sprachen und ihre eigenen Regeln: „Hunde loslassen“ für 2 zum Start, die Abschwächungen von Leeroy Jenkins, Kommandant der Kriegshymnenfeste, Yogg-Saron und Anregen, die alte Schadensreihenfolge von „Prankenhieb“, die Murlocanführer vor und nach 6.2, Marin der Fuchs und SN1P-SN4P vor ihren Erweiterungen und vieles mehr.
- Die Versionswahl in der Spielebibliothek: Versionen nach Epochen, jede mit Datum und dem, was sich änderte. „Versionen vergleichen“ zeigt jede Karte, die sich zwischen zwei beliebigen Versionen unterscheidet: links wie in der ersten, rechts wie in der zweiten, die Änderungen rot umkreist; darunter die hinzugekommenen und entfernten Karten, mit Filtern nach Klasse, Änderung und Name.
- Standard und Wild ab „Das Flüstern der Alten Götter“: die Sets jedes Formats ihrer Zeit, ein Standardspiel erzeugt nur Standard-Zufallskarten, Wild-Decks sind markiert, der Deckbauer filtert nach Format. Die Arena jeder Version draftet die Karten und Sperren ihrer Zeit. Jede Version hat eigene Decks von HearthPwn — 2370 insgesamt.
- Spiele auf dem Server: Der Bildschirm „Spielen“ wählt Version und Modus. Jede Version und jeder Modus hat eine eigene Rangliste und eigene Gegner.
- Die Debug-Werkzeuge kennen jede Mechanik: Der Szeneneditor nimmt Heldenkarten, jede Heldenfähigkeit, Quests, Schlüsselwörter und Tags mit Zahl, Buffs und das Todesröcheln einer anderen Karte auf jeder Karte. Jede Karte hat eine Reihe von Szenarien — allgemeine und über sechshundert knifflige Wechselwirkungen aus allen Erweiterungen — mit „bestanden“/„nicht bestanden“ und einem Durchgang durch das ganze Spiel Karte für Karte; die Markierungen werden als JSON exportiert.
- Das Bild einer Karte lässt sich in ihrem Fenster verschieben und vergrößern: art/<Set>/framing.json eines Bildsets, überall befolgt, wo das Bild zu sehen ist.
- Die Rangliste jeder Version folgt den Regeln ihrer Zeit: Sterne pro Rang, Siegesserienbonus, Rangböden, Saisonrücksetzung (ab 2018: 4 Ränge unter dem besten, nie unter 20, wenn man einmal 15 erreicht hat), die Neulingsränge 50–26 ab Oktober 2018; die Rangnamen wie damals im Spiel. Die Arena geht immer bis 12 Siege oder 3 Niederlagen. In der Arena ihrer Versionen kommen die 28 Karten der „Tavernen der Zeit“ und 9 BlizzCon-Karten dazu, ab Patch 14.2 Zayle, Schattenmantel, mit ihren fünf Decks.

### Geändert
- Ein Spiel vom Server, aus einer Datei oder vom Gegner per Code-Spiel installiert sich im Hintergrund und hängt nicht mehr bei 99 %: Die Prüfung eines 60-MB-Pakets dauert Bruchteile einer Sekunde statt 7–19 Sekunden. Währenddessen kann man den Bildschirm verlassen oder eine Partie spielen; ein kleines Feld auf jedem Bildschirm zeigt den Schritt. Beim Hochladen eines eigenen Spiels auf einen Server und im Adminbereich sind die Schritte des Servers zu sehen.
- Handys und faltbare Handys: Jeder Bildschirm ist bei jeder Größe und nach jedem Falten, Aufklappen oder Drehen ganz zu sehen; Menüs scrollen nicht mehr wie eine Webseite.
- Solange der Tisch noch den Zug des Gegners zeigt, verrät deine Seite nichts: keine Kartenhervorhebung, der Knopf zeigt weiter „Zug des Gegners“; alles leuchtet nach den Animationen zugleich auf.

### Behoben
- Spielverlauf: Ein magnetischer Diener, der verschmilzt, bekommt eine richtige Zeile („… verschmilzt mit …“) statt des rohen Worts „fuse“.
- Kartentext ohne festes Layout: Eine Zeile nur aus Schlüsselwörtern bleibt eine eigene Zeile, wie im Spiel (Zilliax setzt „Magnetisch“ nicht mehr in eine Zeile mit „Gottesschild“).
- Die einzelnen Spiele bekommen die Korrekturen, die beim Bau der Versionen gefunden wurden: Schiffskanone feuert nach dem Kampfschrei des Piraten, Schatten des Nichts zerstört sich nicht mehr, Machtwort: Ruhm heilt den Zaubernden, Schössling ist eine Druidenkarte, der Nebelrufer bufft auch das Deck, Schuss aus dem Hinterhalt sieht das Schaf des Verwandlungstranks, und die Dunkelheit zählt nicht mehr für Dschungelriesen.

## [0.72.2] - 2026-11-20

### Geändert
- Neue Versionen erscheinen schneller: Der GitHub-Build nutzt wieder seinen Cache der Rust-Bibliotheken, die Spieltests laufen, während die Builds für macOS und Windows entstehen, das Release-Tag baut das Spiel nicht mehr ein zweites Mal, und der Server lädt sein Update direkt von GitHub.

## [0.72.1] - 2026-11-20

### Hinzugefügt
- Admin-Panel, Spiele: Pakete lassen sich ankreuzen (einzeln, eine ganze Liste oder alle) und zusammen löschen. Die Bestätigung zählt auf, was gelöscht wird; ein Paket, das sich nicht löschen ließ, bleibt angekreuzt, und die Meldung nennt den Grund.

### Behoben
- Kollisionsbeschleuniger: Nach dem Treffer des Helden greift der Diener einen Nachbarn an, mit Schaden in beide Richtungen. Vorher fand dieser Angriff nie statt. Massenhysterie führt jetzt auch gegen befreundete Diener einen echten Angriff aus, daher lösen Angriffseffekte und Geheimnisse dabei aus.

## [0.72.0] - 2026-11-19

### Hinzugefügt
- Rastakhans Rambazamba 2018 (4. Dezember 2018): Überwältigen für überschüssigen Schaden im eigenen Zug, ein Loa und ein Geist für jede Klasse, Zul'jin wirkt jeden gespielten Zauber erneut, Hakkars Verderbtes Blut in beiden Decks; die vier neuen Klassikkarten vom November 2018.
- Dr. Bumms Geheimlabor 2018 (7. August 2018): magnetische Diener, die mit Mechs verschmelzen, Omega-Karten für 10 Manakristalle, Projekte für beide Spieler, Dr. Bumm mit einer neuen Heldenfähigkeit in jedem Zug, Wurbelfitz' Decks, Bomben im Deck des Gegners.
- Verschwörung der Schatten 2019 (9. April 2019): Zwillingszauber kehren noch einmal auf die Hand zurück, Pläne wachsen jeden Zug auf der Hand, Lakaien mit kleinen Kampfschreien, die Schurken der Liga des Bösen: Rafaam verwandelt Hand und Deck in legendäre Diener, Hagatha baut einen Schrecken aus zwei Zaubern, Lazul zeigt Karten aus der Hand des Gegners.
- Der Tisch zeigt, wo ein Effekt trifft. Werden Karten auf der Hand verstärkt, zieht ein Lichtstreifen über die Hand und Pfeile steigen über den Karten auf. Ein Effekt auf ein Deck lässt das Deck anschwellen und einen Ring darüber aufleuchten. Eine neue oder billigere Heldenfähigkeit leuchtet an ihrem Platz auf.
- Eine Karte, die in ein Deck (Eures oder das des Gegners) gemischt wird, fliegt von dem, was sie dorthin geschickt hat, in dieses Deck: vom gespielten Zauber, einem Diener, einem Helden, aus einer Hand oder aus dem anderen Deck. Eine Karte, die der Hand hinzugefügt wird, fliegt ebenfalls aus ihrer Quelle: Lange Finger holt Karten vom gegnerischen Helden, eine Karte von einem Diener kommt aus dem Diener. Eine Karte, die Ihr nicht sehen dürft, fliegt verdeckt.
- Tjost: Aus jedem Deck fliegt eine Karte, jede mit dem Namen ihres Besitzers und groß daneben ihren Kosten. Die gewinnende Karte leuchtet auf, die verlierende wird dunkel, dann gehen beide zurück in ihre Decks.
- Effekte bei Spielbeginn sind auf dem Tisch zu sehen. Die Karte von Baku die Mondschlingerin oder Genn Graumähne fliegt in die Heldenfähigkeit, die neu oder billiger aufleuchtet. Aus der Karte von Prinz Malchezaar fliegen fünf legendäre Diener ins Deck, und der Verlauf hat eine Zeile für ihn.
- Ein Zauber mit Ziel wird beim Zielen zu einem Lichtwirbel seines Elements am Anfang des Pfeils. Zurück zur Hand gebracht, ist er wieder eine Karte. Der Gegner sieht weiterhin nur den Pfeil von der Kartenrückseite.
- Ein ausgelöstes Geheimnis erscheint groß direkt über seinem Platz: Die Rückseite wächst und dreht sich zur Karte um, mit dem eigenen Aufdeckgeräusch des Geheimnisses.
- Die Schaltfläche „Zug beenden“ dreht sich auf ihre andere Seite, wenn der Zug zum Gegner wechselt und zurück.
- Der Verlauf hat Zeilen für verstärkte verdeckte Karten: „3 Karten im Deck des Gegners erhalten +1/+1“.
- Hält man das Handy hochkant, bittet das Spiel darum, es zu drehen. Quer gehalten füllen alle Bildschirme außer der Partie die ganze Breite, der Text ist größer, und was in der Höhe nicht passt, lässt sich mit dem Finger scrollen.

### Geändert
- Die Symbole für Angriff, Leben, Rüstung und Haltbarkeit sitzen in den Ecken der Karte und ragen ein wenig über den Rand, das Schwert des Angriffs zeigt nach außen. Der Text bekommt etwa ein Fünftel mehr Platz. Kartentexte werden neu eingepasst: größer, wo sie passen, nach Wörtern umbrochen, mit engeren Zeilen, wenn es sonst nicht passt. Kein Text eines Spiels ragt mehr aus seinem Rahmen oder verschwindet unter den Symbolen, weder auf der Hand noch beim Kartentausch noch auf der großen Karte. Der Seltenheitsstein verdeckt den Namen nicht mehr, und die Kopienzahl im Deckeditor steht auf einem dunklen Schild.
- Neben der großen Karte stehen nur ihre eigenen verwandten Karten: bei einem nicht identifizierten Gegenstand seine vier Varianten. Sind es mehr als sechs, drehen sie sich langsam wie ein Rad, von der Seite gesehen. Karten mit drei Klassen tragen oben rechts ein Zeichen mit ihren Klassen statt einer Zeile unter der Karte. Die Kopie durch Echo hüllt graues Feuer ein statt einer Abdunklung, ihr Text liest sich wie bei jeder Karte. Eine passive Heldenfähigkeit wie die von Hagatha zeigt keine Kosten mehr.
- Die Zahlen der Karten auf der Hand sind gefärbt wie auf dem Brett: Angriff und Leben über den aufgedruckten grün, darunter rot, und sie leuchten auf, wenn sie sich ändern. Die Kosten einer Heldenfähigkeit sind grün, wenn sie billiger, und rot, wenn sie teurer wurde. Der Angriff einer Waffe unter dem aufgedruckten ist jetzt rot.
- Schaden und Einfrieren kommen im selben Moment: Frostblitz, Kältekegel, Blizzard und der Schlag eines Wasserelementars treffen und frieren zugleich ein.
- Neues Einfrieren: Eiskristalle wachsen vom Rand über das Porträt, Reif liegt am Rand, Glanzlichter laufen über das Eis. Taut ein Diener oder Held auf, schmilzt das Eis wieder.
- Das Training hat drei Schritte: das Deck, der Gegner, dann die Stärke des Bots als Liste von leicht bis am schwersten, jede Stufe mit einem Bild ihrer Stärke. Ein neues Deck beginnt mit der Wahl des Helden nach Porträts, in einem Raster drei mal drei. Das Fenster des Turniermatches klappt zu einem Knopf oben auf dem Bildschirm zusammen und öffnet sich daraus wieder. Es verdeckt das Spiel nicht mehr, weder den Mulligan noch das Ergebnis.
- Der Dschungel-Mondkin ist in den Spielen von „Die Forscherliga“ bis „Der Hexenwald“ wieder ein Wildtier, wie in Hearthstone bis Patch 11.4 (2018). Er hatte keinen Typ, und Karten, die Wildtiere suchen, zählten ihn nicht.

### Behoben
- Eine Partie auf dem Server (gewertet, ungewertet, Arena, gegen einen Bot) friert nach einer Wahl, die nichts Sichtbares ändert, nicht mehr ein. So war es bei der Anpassung des Bösartigen Jungtiers nach seinem Angriff: Wer Spott, Windzorn oder Gottesschild wählte, konnte bis zum Ende des Zuges nichts mehr tun, erst der Zugtimer beendete den Zug.
- Auf dem Bildschirm „Spiele“ lässt sich die rechte Leiste mit der Beschreibung des Spiels scrollen, und die Knöpfe „Dieses Spiel spielen“ und „Löschen“ stehen darunter und sind immer zu sehen. Bei einer langen Beschreibung rutschten sie unter den unteren Fensterrand, auch auf dem Handy.
- Die Musik eines legendären Dieners beim Ausspielen folgt jetzt der Lautstärke der Soundeffekte statt der Musik. Bei leiser Musik ging sie unter den Geräuschen der Karte fast unter, bei ausgeschalteter Musik war sie gar nicht zu hören.
- Die Musik eines legendären Dieners erklingt beim Ausspielen wieder in einem Spiel mit eigenen Originalklängen. Solange kein Klangset von Hand gewählt war, lief das generierte: Die Sprüche der Karten waren zu hören, die Musik der legendären Diener und die eigenen Klänge der Karten nicht. Jetzt spielt das eigene Original-Klangset eines Spiels, bis Ihr ein anderes wählt.
- Die Bildschirme außerhalb einer Partie sind aufgeräumter. In der Spielebibliothek hat jedes Spiel eine eigene Bildkachel mit seinem Namen, darunter den vollen Namen mit Jahr und die Dateigröße in der Sprache der Oberfläche; ein Fehler beim Hinzufügen einer Datei ist ganz zu lesen. Meldungen brechen auf mehrere Zeilen um, schließen sich mit einem Kreuz und erscheinen auch ohne Anmeldung an einem Server. Freundesliste, Chat und Serverfenster lassen den Bildschirm dahinter nicht mehr durchscheinen, und ein gespeichertes Tag erscheint sofort in der Liste. Anmeldefehler, die Ergebnisse der Paketprüfung und eine falsche Serveradresse werden in der Sprache der Oberfläche erklärt. In den Wiederholungen enden lange Namen mit Auslassungspunkten, und „Ansehen“ ist bei einem Spiel, das nicht auf diesem Gerät ist, ausgeschaltet; der Hinweis sagt, was fehlt.
- Spieltitel stehen jetzt in Alegreya SC. In der alten Schrift sah eine 1 wie ein I aus und „OO“ verschmolz zu Ringen; die neue hat Kyrillisch, darum sehen russische Titel aus wie die englischen.
- Das Spiel im Browser belegt nicht mehr mit jeder Partie mehr Speicher. Jedes gespielte Musikstück blieb für immer im Speicher der Seite, etwa 30 MB pro Partie, und nach einigen Stunden Turnier wurde der Browser langsam. Außerdem zeichnet die Turnierliste nicht mehr jede Zeile in jedem Bild neu, und die Seite eines Turniers aktualisiert sich, während Bots darin spielen, höchstens einmal pro Sekunde.
- Lange Namen werden nicht mehr abgeschnitten und laufen nicht mehr in den Text daneben. Der Heldenname in der Deckliste, der Name des Gegners in der Arena und der Name des Spiels in der Kopfzeile der Lobby gleiten langsam hin und her, die Beschreibung eines fertigen Decks wird umbrochen, und der Deckcode im Exportfenster ist ganz zu sehen. Die Deckfenster haben einen eigenen Hintergrund, ein Importfehler bleibt im Fenster. Die angebotenen Arena-Karten verdecken die Regelzeile nicht mehr, das Ergebnis der letzten gewerteten Partie bleibt nicht mehr auf den Arena-Bildschirmen stehen, der Schalter „Vollbild“ ist auch ausgeschaltet gut zu sehen, der Hinweis im Tutorial ist auch auf dem hellen Tisch lesbar, und der Name des Spiels auf der Turnierseite ist übersetzt.
- Der Spieltisch ist aufgeräumter. Quest und Geheimnisse stehen im Halbkreis über dem Heldenporträt, der Zähler der Quest liegt nicht mehr auf dem Rahmen. Die Manaanzeige hat einen eigenen Hintergrund vor der Hand, die letzte Karte verdeckt ihre Ziffern nicht mehr. „Partie aufgeben?“ öffnet sich in einem eigenen Fenster, durch das Ergebnisbild scheint der Tisch nicht mehr, die Schaltfläche „Gegnerischer Zug“ bleibt im Fenster, und der Countdown beim Kartentausch ist größer. Ein zweiter Rechtsklick oder Tipp schließt die Emotes. Hat eine Karte mehr als sechs Hinweise, laufen sie langsam von unten nach oben im Kreis. Lange Namen im Zugfenster des Verlaufs brechen in eine zweite Zeile um.
- Zuschauen und Aufzeichnungen. Die Partieuhr zeigt Zuschauern die Zeit seit Spielbeginn statt 0:00. Statt des Zuschauerbanners steht ein Auge unter der Freunde-Schaltfläche; ein Druck darauf zeigt, wer gegen wen spielt. Ein eingeklappter Chat ist in der Partie schmal und steht neben dem Spielernamen, die Hand bleibt frei. Im Aufzeichnungsbetrachter passen Zug, Namen und Ergebnis in die untere Leiste, und der Spielername neben dem Tisch bricht nach Wörtern um. Ein neuer Name auf dem Server oder im Profil hat jetzt höchstens 16 Zeichen; längere ältere Namen werden mit „…“ gezeigt.

## [0.71.1] - 2026-11-13

### Behoben
- Eine Partie friert in den großen Spielen, etwa im Hexenwald, nicht mehr eine halbe Minute ein, wenn eine Karte zum ersten Mal Schaden zufügt oder heilt (so beim Koboldbibliothekar, der den eigenen Helden trifft) oder eine Karte ohne Bild gezeichnet werden muss. Das Spiel plante dabei die gezeichneten Bilder aller Karten auf einmal; jetzt dauert das einen Augenblick.

## [0.71.0] - 2026-11-12

### Hinzugefügt
- Eine FPS-Anzeige: Der Schalter „FPS-Anzeige“ in den Einstellungen (standardmäßig aus) zeigt die Bilder pro Sekunde klein in der linken oberen Ecke jedes Bildschirms.
- Opus-Ton: Alle Klänge, Sprachzeilen und die Musik der Pakete sind jetzt Opus, und das Spiel gibt sie auf jeder Plattform wieder, auch im Browser. Bessere Qualität: Sprache 48 kbit/s, Klänge 96 kbit/s, Musik 128 kbit/s.
- Pakete können Karten Klänge nach Rolle geben: Zielen (klingt, solange ein Ziel gewählt wird), Geschoss, Treffer, Auslösen, Aufdecken eines Geheimnisses, Fortschritt einer Quest, Zerbrechen einer Waffe; Musik für die Mulligan-Phase, Sieg und Niederlage. Eine Karte ohne eigenen Klang spielt den allgemeinen.

### Behoben
- Die Menümusik ist wieder im gebauten Spiel: Sie fehlte in den Builds.
- Heldenfähigkeiten, das Aufdecken eines Geheimnisses, der Fortschritt einer Quest und der Zugbeginn sind im Spiel wieder zu hören; der Klang „Ihr Zug“ ertönt nur in Ihrem Zug.

## [0.70.0] - 2026-11-12

### Hinzugefügt
- **Elf neue Spiele, die Erweiterungen nach Naxxramas.** Jedes enthält alle Karten der Spiele davor (Basis, Klassik, Naxxramas und so weiter der Reihe nach), und jede Karte ist so, wie sie am Erscheinungstag der Erweiterung war: Kosten, Werte, Volk, Texte in 8 Sprachen. Jedes Spiel hat eigene Deckvorlagen der damaligen Meta (10 bis 19), Bots, die es spielen, ein eigenes Aussehen und ein Set-Symbol.
- Goblins gegen Gnome 2014 (Karten vom 8. Dezember 2014): Mechs, Ersatzteile, Mega-Windzorn, Mimirons Kopf.
- Der Schwarzfels 2015 (2. April 2015): Drachen und Karten „wenn Ihr einen Drachen auf der Hand habt“, Imperator Thaurissan, Nefarian.
- Das Große Turnier 2015 (24. August 2015): Inspiration, Tjoste, verbesserte Heldenfähigkeiten.
- Die Forscherliga 2015 (12. November 2015): Entdecken, Reno Jackson, Brann Bronzebart.
- Das Flüstern der Alten Götter 2016 (26. April 2016): C'Thun und seine Rituale, N'Zoth, Yogg-Saron und die zwölf Änderungen an Klassik-Karten von diesem Tag.
- Eine Nacht in Karazhan 2016 (11. August 2016, der erste Flügel): die Portale, Medivh der Wächter und Atiesh, Prinz Malchezaar, Barnes.
- Die Straßen von Gadgetzan 2016 (1. Dezember 2016): Jadegolems, Kazakus, Karten für drei Klassen zugleich.
- Reise nach Un'Goro 2017 (6. April 2017): Quests und ihre Belohnungen, Mutieren, Elementare, ruhende Diener.
- Ritter des Frostthrons 2017 (10. August 2017): die Heldenkarten der Todesritter, Lebensentzug, eine Zombiebestie aus zwei Wildtieren.
- Kobolde & Katakomben 2017 (7. Dezember 2017): Diener direkt aus dem Deck aufs Spielfeld, wachsende Zaubersteine, legendäre Waffen.
- Der Hexenwald 2018 (12. April 2018): Echo, Eifer, Karten für Decks nur mit geraden oder nur mit ungeraden Kosten (Genn und Baku).
- Die neuen Spiele sind nicht in den Client-Builds, daher sind die Apps für Desktop, Android und Web nicht größer geworden. Ein Spiel lädt man von einem Server herunter oder installiert die Datei ClassicHS-x.y.z-<Spiel>.cardpack von der Release-Seite. Jedes Spiel steht für sich und braucht kein anderes: Es bringt die Bilder der älteren Karten mit, die neuen Karten haben einfache gezeichnete Bilder.
- Karten auf der Hand, deren Bedingung gerade erfüllt ist, leuchten gelb: Combo, „wenn Euer Deck keine doppelten Karten enthält“, „wenn Ihr einen Drachen auf der Hand habt“ und mehr.
- Karten der Erweiterungen zeigen ihr Set-Symbol, auch neben der großen Karte; die Sammlung hat einen Set-Filter.
- Spielfeld und Spielverlauf zeigen die neuen Mechaniken: eine Tjoste mit einer Karte aus jedem Deck, den Fortschritt einer Quest neben ihrem Helden, ruhende Diener, einen Extrazug, Heldenkarten mit ihrer Rüstung, Lebensentzug, Karten mehrerer Klassen.
- In Eurem eigenen lokalen Paket mit Klängen haben legendäre Karten eigene Musik: Sie spielt, wenn die Karte ausgespielt wird, und die Hintergrundmusik wird so lange leiser.

### Geändert
- Die Lunte des Zuges brennt zur Schaltfläche „Zug beenden“ hin, wie in Hearthstone.
- Jede Seite hat höchstens 5 Geheimnisse, wie in Hearthstone seit 2014. Ein sechstes Geheimnis lässt sich nicht von der Hand ausspielen, der Irre Wissenschaftler lässt sein Geheimnis bei fünf im Deck, und die Mystikerin von Kezan zerstört ein Geheimnis, statt es zu übernehmen.
- Ein Paket darf bis zu 1 GiB groß sein (2 GiB entpackt), im Client und auf einem Server, auch das Paket eines Spielers. Der Server liest ein Paket stückweise von der Festplatte und hält es nie ganz im Speicher.
- Der Server installiert seine mitgelieferten Spiele im Hintergrund: Nach einem Update nimmt er sofort Spieler an, und ein neues Spiel erscheint in der Liste, sobald es seine Prüfung bestanden hat.

### Behoben
- Ein Bot, der seinen Zug nicht machen kann (etwa nach einem Fehler im Skript einer Karte), wiederholt ihn nicht mehr endlos, sondern hält mit einem Fehler an.
- Der deutsche Text der verbesserten Heldenfähigkeit des Paladins in Klassik zeigt keine leeren Klammern mehr.

## [0.67.0] - 2026-11-11

### Hinzugefügt
- Bots in Turnieren: Der Ersteller fügt Bots einer Stufe hinzu (Leicht, Mittel, Schwer, Superschwer — je zwei auf dem Server) bis zur Spielergrenze und kann sie entfernen. Bots bringen Decks des Spiels mit, nehmen ihre Matches an, bannen, wählen ein Deck und spielen jedes Spiel zu Ende; ihre Matches laufen gleichzeitig. Der Ersteller kann die Matches des Turniers immer ansehen; Wiederholungen bleiben erhalten. Ein Bot, der in einem anderen Turnier spielt, ist erst nach dessen Ende frei.

## [0.66.0] - 2026-11-10

### Hinzugefügt
- Admin-Panel, Spielerseite: je Spiel — der Rang (Rang, Sterne, Legende, Serie, versteckte MMR; Zurücksetzen auf den Saisonstart), die Spieleinstellungen, die Decks (Karten, Code kopieren, aus einem Code hinzufügen mit Regelprüfung, umbenennen, löschen, an einen anderen Spieler kopieren); der Arena-Lauf (Siege, Niederlagen, zurücksetzen, beenden); das Kürzel. Änderungen erreichen den Spieler sofort, wenn er online ist, und kommen ins Protokoll. Ein Deckcode (Hearthstone-Format) lässt sich überall kopieren, wo das Admin-Panel Decks zeigt: Statistik, Seite eines Matches, Turnierteilnehmer.

## [0.65.0] - 2026-11-10

### Hinzugefügt
- Superschwer auf dem Server: Die Bots des Admins können so spielen, und eine Legende im gewerteten Modus, die lange auf einen Gegner wartet, bekommt einen superschweren Auto-Bot statt eines schweren (3 Sekunden je Entscheidung auf dem Server).

## [0.64.0] - 2026-11-10

### Geändert
- Der superschwere Bot im Training ist stärker: Er sucht einen Plan für den ganzen Zug (Strahlsuche), sieht die Antwort des Gegners und seinen eigenen nächsten Zug und bewertet Stellungen mit einem aus 2000 Spielen gelernten Modell. Gegen Schwer gewinnt er 60 % der Spiele (400 Spiele mit 19 Decks), gegen Mittel 72 %. Wie bisher denkt er bis zu 6 Sekunden je Entscheidung und ist 10 Sekunden vor dem Ende seines Zuges fertig.

## [0.63.0] - 2026-11-10

### Hinzugefügt
- Admin-Panel, Statistik: eine Matrix Klasse gegen Klasse (Siegquote der Zeile gegen die Spalte, Spiele, Rot bis Grün, Spiegelduelle auf der Diagonale, Summe je Klasse); frühere Zeiträume wählbar — gestern, jeder frühere Tag, Woche, Monat, Jahr. Tagesstatistiken von Decks und Karten bleiben 400 Tage; die Statistik braucht fast nur noch halb so viel Platz.

## [0.62.0] - 2026-11-10

### Hinzugefügt
- Admin-Panel: die Version des Servers in der Ecke jeder Seite; die Übersicht zeigt, wie viel Platz Datenbank und Paketspeicher belegen.
- Admin-Panel: die Wiederholung jedes Spiels direkt auf seiner Seite — „Play“ öffnet sie unten wie im Client (ein verkleinerter Web-Build nur mit der Wiederholungsansicht; das Paket des Spiels holt er vom Server). Sie schließt mit ihrem Kreuz oder auf einer anderen Seite.
- Admin-Panel: Statistiken wie bei HSReplay je Spiel — Siegquoten der Klassen nach Modus und Rang, die 20 besten Decks und die 5 besten jeder Klasse, Karten (in wie vielen Decks, Kopien, Siegquote der Decks, wie oft gespielt und die Siegquote gespielt, die Mulligan-Wahl: behalten oder getauscht), für diese Stunde, diesen Tag, diese Woche, diesen Monat, dieses Jahr und insgesamt, mit Diagrammen und englischen Kartennamen. Nach jedem Spiel aktualisiert; frühere Spiele kommen aus ihren Wiederholungen.

## [0.61.0] - 2026-11-10

### Hinzugefügt
- Die Bots des Servers spielen jedes Spiel auf dem Server, nicht nur Classic: jedes mitgelieferte oder hochgeladene Spiel. Findet sich in der im Admin-Panel eingestellten Zeit kein Gegner, kommt ein Bot mit einem Deck aus den Vorlagen dieses Spiels (oder dem Startdeck einer Klasse) und spielt mit dessen Karten.
- Im Training ist der superschwere Bot zurück — der erste schwere Bot: Er wägt jede Aktion in bis zu 200 Annahmen über die verdeckten Karten und den ganzen Zug des Gegners ab. Er denkt, solange von seinem Zug mehr als 10 Sekunden übrig sind, nimmt dann das Beste, das er fand, und spielt den Zug schnell zu Ende — so hängt er nie und verpasst keinen Zug.

## [0.60.0] - 2026-11-10

### Hinzugefügt
- **Ein neues Spiel, Naxxramas 2014**: alle Basis- und Klassik-Karten und alle 30 Karten des Fluchs von Naxxramas mit ihren Spielsteinen, jede wie bei der Veröffentlichung des Abenteuers (22. Juli 2014): Totengräber +1/+1, Schlammrülpser 3/5, Reinkarnation für 2, kein Volk Untote, der Adlerhornbogen wächst nur mit eigenen Geheimnissen (Patch 1.1.0.6024).
- Neue Mechaniken in der Engine: doppelte Todesröcheln (Baron Totenschwur), Giftig (Maexxna), in diesem Zug gestorbene Diener kehren zurück (Kel'Thuzad), gegnerische Zauber kosten mehr (Loatheb), Feugen und Stalagg, Verrückter Wissenschaftler, Giftsaat, Reinkarnation und mehr.
- 10 Deckvorlagen der Meta von 2014, Bots, die Naxxramas spielen, ein eigenes Aussehen (Menü, Spielfeld, Ergebnisbildschirme) und vereinfachte 2D-Bilder für die neuen Karten; es wird wie ein normales Paket installiert und ist auf dem Server.

## [0.51.0] - 2026-11-10

### Geändert
- Classic- und Basic-Karten sind wie im Juni 2014 (der letzte Patch vor Naxxramas), nach den Spieldaten jener Zeit und der Historie im Hearthstone Wiki: Rädelsführer der Defias 2/2; Verdammnis verursacht 2 Schaden und ruft einen der sechs Dämonen von 2014; der Adlerhornbogen wächst mit jedem aufgedeckten Geheimnis; die Lachende Schwester kostet 3; die Sukkubus ist zurück (nicht der Teufelspirscher); Schatten des Nichts verschwindet am Ende des Zuges; die Mechs und Untoten von 2014 haben kein Volk; 37 Kartentexte und über 40 Namen wie 2014 in jeder Sprache.
- Nozdormu wirkt: Solange er auf dem Feld ist, dauert ein Zug 15 Sekunden — auf einem Server, im Training gegen den Bot und im Codespiel (mit Lunte).

### Hinzugefügt
- Die originale Vertonung von Karten und Helden im eigenen lokalen Paket: Klang und Satz eines Dieners beim Landen, Angreifen und Sterben, Zauberklänge, Emotes und Sätze der Helden (nicht genug Mana, kann nicht angreifen, Spielbeginn). Das Paket wird lokal gebaut (tools/fetch_original_sounds.py, pack.py --sound-set und --voice) und nirgends hingeschickt.
- Im eigenen lokalen Bildpaket: die Bilder von 2014 der Karten, deren Bild sich später änderte (Sukkubus, Windzornharpyie, Geheimnishüterin, Ausweiden, Biss, Tödlicher Schuss, Schädelbruch).

### Behoben
- Effekte während eines Angriffs geschehen auf halbem Weg: Der Angriff hält an, das Geheimnis wird aufgedeckt und wirkt vollständig (Edles Opfer — der Angriff geht in den Verteidiger, Irreführung — zum neuen Ziel, Eiskältefalle — der Angreifer fliegt zurück auf die Hand, Verdampfen — der Angreifer stirbt unterwegs, Explosive Falle), auch die Heilung des Echtsilberchampions auf halbem Weg.
- Gottesschild platzt im selben Moment, in dem der Angreifer seinen Schaden nimmt.
- Die Haltbarkeit einer Waffe unter dem Kartenwert ist rot, wie verletztes Leben.
- Zauberschaden an einem Diener hat einen neuen magischen Effekt; ein schlafender Diener lässt grüne z aufsteigen; versteckte Effekte (Verderbnis und andere) sind am Diener markiert und in seiner großen Karte beschrieben.
- Abgeworfene Karten fliegen nach oben und verbrennen; eine aus der gegnerischen Hand kopierte Karte kommt aus dieser Hand.
- Das Paket eines Spielers auf einem Server darf bis zu 128 MiB groß sein (wie im Client).

## [0.50.0] - 2026-11-09

### Hinzugefügt
- **Turniere** auf einem Server: Jeder erstellt eins im Spielmenü unter „Turniere“. Formate: K.-o. (ein oder zwei Leben, mit Verliererrunde), Schweizer System, Jeder gegen jeden, Teams (Scheveningen). Serien Conquest oder Last Hero Standing, Bo1 bis Bo7, mit oder ohne Bans. Anmeldung, Decks verschiedener Klassen, der Turnierbaum, Plätze mit Medaillen für die ersten 3, Tabs Bevorstehend, Beendet, Geschlossen. Eine Minute für jeden Schritt eines Matches (Spiel annehmen, Bann, Deckwahl).
- **Wiederholungen**: Jedes Serverspiel wird gespeichert; die letzten 10 Spiele stehen im Spielmenü unter „Wiederholungen“. Ansehen mit Spulen nach Zug und Aktion, beide Hände offen. Export und Import einer Wiederholungsdatei.
- **Zuschauen** beim Spiel eines Freundes: „Zuschauen“ in der Freundesliste. In Turnieren dürfen der Ersteller und ausgeschiedene Spieler Matches mit offenen Händen ansehen, wenn der Ersteller es erlaubt.
- **Registrierung mit Einladungsschlüssel**: Der Admin schaltet sie im Admin-Panel ein, erstellt Schlüssel (Notiz, Anzahl der Nutzungen) und sieht, wer mit welchem Schlüssel kam.
- Im Admin-Panel: die Wartezeit, bis statt eines echten Gegners ein Bot kommt (0 bis 10 Minuten), die Seiten für Einladungsschlüssel und Turniere, der Download einer Wiederholung.
- Parallaxe im Hauptmenü: Bild, Partikel und Staub folgen der Maus oder der Neigung des Handys.

## [0.42.2] - 2026-11-05

### Geändert
- Touchscreen: Aus der kleinen Hand lässt sich keine Karte mehr direkt ziehen. Das erste Tippen öffnet nur die Hand (wie in 0.42.0).

## [0.42.1] - 2026-11-05

### Behoben
- Die Suche nach einem Serverspiel mit einem auf dem Server gespeicherten Deck endete nie: Der Server lehnte das Deck wegen eines Notizfelds ab. Jetzt sendet der Client es nicht mehr, der Server nimmt solche Decks an, und eine Ablehnung beendet die Suche.
- Serverspiele (Arena, gewertet, ungewertet) froren ein, wenn ein Diener aufs Feld kam: Die Nummern in der Antwort des Servers passten nicht zu denen auf dem Tisch.
- Ein volles Deck verdeckt den Spieltimer nicht mehr: Der Stapel wächst nach unten.
- Ein Diener, der während einer Animation aufs Feld gezogen wird, steht sofort auf seinem Platz und wartet dort, statt in die Hand zurückzugehen.
- Touchscreen: Du kannst eine Karte sofort aus der kleinen Hand ziehen, ohne sie erst mit einem Tippen zu öffnen.

## [0.42.0] - 2026-11-03

### Hinzugefügt
- Touchscreen (Android und Browser): Die Hand liegt klein unten rechts; ein Tippen öffnet sie, ein Tippen daneben schließt sie.
- Touchscreen: Ein Tippen auf eine Handkarte zeigt sie nur. Gespielt wird eine Karte nur, wenn du sie über das untere Drittel des Bildschirms ziehst; tiefer losgelassen, geht sie zurück in die Hand.
- Touchscreen: Alle Listen (Decks, Sammlung, Spiele, Server, Freunde, Chat, Verlauf und mehr) scrollen mit dem Finger, auch wenn der Zug auf einer Schaltfläche beginnt; ein schnelles Wischen scrollt weiter.
- Touchscreen: Langes Drücken zeigt den Tooltip (die Karten im Deck, deinem und dem des Gegners; warum ein Deck nicht spielbar ist; was die Schaltflächen tun) und wirkt wie ein Rechtsklick (Emotes deines Helden).
- Touchscreen: In der Sammlung und im Arena-Draft fügt ein Tippen die Karte hinzu; langes Drücken zeigt sie nur.

### Geändert
- Das Deck auf dem Tisch ist mit vielen Karten deutlich dicker und mit wenigen dünner.

### Behoben
- Ein Diener, den du ablegst, steht im gewählten Platz, während sein Kampfschrei wirkt, und bewegt sich danach nicht mehr (früher ging er kurz zur Hand zurück und flog wieder heran).

## [0.41.1] - 2026-11-03

### Behoben
- „Ein Spiel hochladen“ auf einen Server bietet jetzt auch deinen eigenen Build eines Spiels an, das der Server schon hat (gleiche Regeln, eigene Bilder): etwa Classic mit deinem eigenen Bildersatz.

## [0.41.0] - 2026-11-03

### Hinzugefügt
- Ein Tutorial für Neonfall: sechs Missionen mit ihren Bossen, von der ersten Karte bis zu allen Mechaniken des Spiels, in acht Sprachen.
- Beim Hinzufügen eines Spiels aus einer Datei sieht man, was passiert: Lesen der Datei mit Fortschrittsbalken, dann die Prüfung.

### Behoben
- Im Classic-Paket fehlten russische Buchstaben: Seine Titelschrift kennt kein Kyrillisch. Fehlende Buchstaben kommen jetzt aus der Schrift des Clients, und der Titel im Spielmenü steht in Großbuchstaben.
- Ein Diener mit Kampfschrei landet zuerst auf dem Feld (die anderen rücken zur Seite), dann wirkt der Kampfschrei, dann steht er fest.
- Eine Karte, die eine andere Karte zieht (Novize Ingenieur), kommt aus dem Deck, nicht vom Diener.
- Der eigene Bildersatz eines importierten Pakets (aus dem Ordner seines Erstellers gebaut) ist jetzt wählbar.

## [0.40.0] - 2026-11-03

### Geändert
- Das Spiel heißt **Classic Heroes Showdown** (kurz Classic HS). Es ist jetzt eine Engine für Kartenspiele: Jedes Spiel ist ein Paket mit eigenen Regeln, Karten, Aussehen, Musik, Tutorial und Deckvorlagen.
- Ein neues Menü: Spielen, Einstellungen, Beenden. Spielen → Direkt (die Spielbibliothek, dann das Menü des gewählten Spiels in seinem Stil) oder Server (Verbindungen, Anmeldung, die Startseite des Servers mit Freunden und den Spielen des Servers).
- Allgemeine Einstellungen: Sprache, Lautstärke, Kartenrücken, Animationstempo, Bildschirmwackeln, Vollbild. Bilder- und Musiksätze werden pro Spiel gewählt (im Servermodus auf dem Server gespeichert); die Debug-Werkzeuge sind in den Einstellungen innerhalb eines Spiels.
- Decks gehören zu ihrem Spiel; auf einem Server sind es die Server-Decks dieses Spiels, lokale Decks lassen sich dorthin kopieren. Keine fertigen Decks mehr in der Liste: Ein neues Deck beginnt leer oder mit einer Vorlage des Pakets.
- Tutorial und Szeneneffekte (Regen, Schnee, Glut) gehören jetzt zum Paket. Das Tavernen-Aussehen ist ins Classic-Paket umgezogen; der Client selbst sieht neutral aus.

### Hinzugefügt
- Paket-Werkzeuge in der Spielbibliothek: ein Spiel aus einem Ordner bauen, prüfen (Dateien, JSON, Lua-Skripte mit Zeilennummer, Bilder, Übersetzungen, Tutorial), Probepartien der Bots spielen, installieren.
- Die Website hat einen Bereich „Für Entwickler“: ein eigenes Spiel erstellen, Kartenskripte in Lua, die API der Engine, Prüfen und Testen, eine interaktive Architekturkarte. Die Startseite ist im Neonfall-Stil.
- Beim Update ziehen die Einstellungen von selbst um: Bilder- und Musiksätze zu Classic, Server zu Verbindungen, deine Decks zu ihrem Spiel.

## [0.32.0] - 2026-11-02

### Hinzugefügt
- Decks lassen sich auf dem Spielserver speichern: das Wolken-Symbol am Deck. Das Deck wird bei jeder Änderung gespeichert und erscheint nach dem Anmelden auf deinen anderen Geräten.
- Ein neuer Bildersatz „Einfach 2D“ für Neonfall.
- Telefone: Langes Drücken auf ein Textfeld öffnet ein Menü (Einfügen, Alles auswählen, Kopieren, Ausschneiden); beim Anmelden gibt es neben dem Passwort eine Schaltfläche „Einfügen“.

### Behoben
- Züge laufen der Reihe nach und Schritt für Schritt ab: Die Karte des Gegners fliegt aus der Hand, ein Pfeil zeigt ihr Ziel, jeder Effekt wird einzeln gezeigt (Arkane Geschosse und Verrückter Bomber treffen nacheinander). Das gilt in beide Richtungen und auch bei schneller Animation.
- Mulligan: Ersetzte Karten gehen ins Deck, neue nehmen ihren Platz ein, dann erscheint die Münze, und die Karten kommen in derselben Reihenfolge in die Hand.
- Android: Ein kopiertes Passwort ließ sich nicht ins Anmeldefeld einfügen.
- Während der Suche nach einem Serverspiel funktioniert nur „Abbrechen“: andere Modi, die Arena, Abmelden und Spielwechsel warten, bis die Suche abgebrochen ist.
- Die Webversion lädt keine alte Version mehr aus dem Cache: Eine neue Version wird beim normalen Neuladen übernommen.

## [0.31.0] - 2026-10-30

### Hinzugefügt
- Training gegen einen klugen Bot in wählbarer Stärke: leicht, mittel oder schwer. Es ist derselbe Bot wie auf dem Server; er sieht nur seine eigenen Karten. Er läuft auf allen Plattformen und offline; der Bot denkt im Hintergrund, das Spiel hängt nicht.
- Server: Wer 30 Sekunden allein in der Warteschlange für Gewertet, Ungewertet oder Arena wartet, bekommt einen Auto-Bot für ein Spiel. Seine Stärke richtet sich nach der verborgenen Wertung des Spielers, in der Arena nach den Siegen des Laufs.
- Arena-Bots nehmen einen zufälligen der drei Helden; der leichte Bot wählt Karten zufällig, der mittlere meist die besten, der schwere immer die besten für seine Manakurve.
- Beim Zeigen auf eine Karte erscheinen die Karten, die sie erschafft oder herbeiruft (Spielsteine, Verwandlungen, Wahlkarten, die Heldenfähigkeit).
- Der Deck-Editor zeigt die Manakurve über der Kartenliste.

### Behoben
- Server-Bots hängen bei vollem Spielfeld nicht mehr minutenlang und verlieren nicht mehr wegen verspäteter Züge. Ein Zug, der nach dem Zugende ankommt, wird ohne Strafe abgelehnt – das schützt auch Spieler mit langsamer Verbindung.
- Die Regel-Engine ist schneller: Kopien einer Partie etwa 10-mal, ein Zug 3,5-mal.

## [0.30.0] - 2026-10-26

### Hinzugefügt
- Das Spiel per Code (direkt, ohne Server) funktioniert jetzt nicht nur im Browser, sondern auch unter Windows, macOS, Linux und Android. Auch plattformübergreifend, zum Beispiel Browser gegen Android.

### Behoben
- Firefox: Strg+V und Cmd+V fügten keinen Text in Felder ein, und ein Klick auf ein Feld öffnete ein „Einfügen“-Menü. Einfügen funktioniert jetzt, und das Menü erscheint nicht mehr.

## [0.29.2] - 2026-10-25

### Behoben
- Android: Die App konnte keinen Spielserver erreichen — Anmelden, Registrieren, Online-Spiel, Herunterladen von Spielen. Dem Build fehlte die Internet-Berechtigung; jetzt ist sie da, und der Build prüft das selbst.

## [0.29.1] - 2026-10-24

### Hinzugefügt
- Server-Verwaltung: ein eigenes Tab-Symbol — die goldene Kachel mit der dunklen Raute aus dem Logo.

## [0.29.0] - 2026-10-24

### Hinzugefügt
- Bots auf dem Server: Der Server lässt eigene Classic-Spieler laufen — gewertet, ungewertet und in der Arena —, damit immer jemand zum Spielen da ist. Die Server-Verwaltung hat eine neue Seite „Bots“: Anzahl, Stärke (leicht, mittel, stark), Modi, Zeitplan und Pausen; Starten und Stoppen im laufenden Betrieb; was jeder gerade tut, sein Spiel aus seiner Sicht, seine letzte Entscheidung und sein Protokoll.
- Bots spielen fair: wie jeder Spieler, über dasselbe Protokoll, und sehen nur ihre eigene Seite; die verdeckten Karten des Gegners schätzen sie nach Wahrscheinlichkeiten.

## [0.28.4] - 2026-10-24

### Hinzugefügt
- Ein neues Bilderset für Classic, „Fotorealistisch“: alle 534 Karten fotorealistisch mit wenigen Details. Auswahl unter Spiele → Classic 2014 → Kartenbilder (oder in den Einstellungen).

### Behoben
- Android: Das Spiel hängt nicht mehr auf dem Startbildschirm. Der Build komprimierte die eingebauten Spiele (Pakete) in der APK, und Android brauchte Minuten, um sie zu lesen; jetzt liegen sie unkomprimiert dort, und das Spiel öffnet sich in wenigen Sekunden.
- Browser: Strg+V (Cmd+V) in einem Textfeld fügt ein, was jetzt in der Zwischenablage ist. Bisher lieferte das erste Einfügen den vorherigen Inhalt (oder nichts), etwa bei einem Passwort aus dem Passwortmanager.
- Android: Das Passwortfeld ist als Passwort markiert, sodass Tastatur und Passwortmanager das gespeicherte Passwort anbieten können; die Serveradresse bekommt eine Adresstastatur.
- Telefone: Ein Textfeld rückt über die Bildschirmtastatur; bisher verdeckte die Tastatur Felder unten auf dem Bildschirm, und man sah nicht, was man tippte. Der Hinweis in der Serverliste läuft nicht mehr unter die Schaltfläche „Schließen“.

## [0.28.3] - 2026-10-24

### Behoben
- Android: Die Regelbibliothek des Spiels ist für 16-KB-Speicherseiten gebaut (Telefone mit Android 15 und neuer). Solche Telefone starteten das Spiel bisher im Kompatibilitätsmodus oder gar nicht.
- Kein voreingestellter Server mehr: Das Spiel startet und läuft ohne Server; einen Server fügst du später unter Einstellungen → Spielserver hinzu (oder mit der Server-Schaltfläche im Online-Spiel).

## [0.28.2] - 2026-10-23

### Hinzugefügt
- Ein neues Bilderset für Classic, „Einfach gemalt“: alle 534 Karten als gemalte Illustrationen mit wenigen Details. Auswahl unter Spiele → Classic 2014 → Kartenbilder (oder in den Einstellungen).

## [0.28.1] - 2026-10-19

### Hinzugefügt
- Ein neues Bilderset für Classic, „Cartoon 2D“: alle 534 Karten im flachen Cartoon-Stil. Auswahl unter Spiele → Classic 2014 → Kartenbilder (oder in den Einstellungen).

## [0.28.0] - 2026-10-16

### Hinzugefügt
- Ein neues Spiel, Neonfall: Cyberpunk im überfluteten Vesper Arc. Drei Champions (Iris Null, Mother Rust, Director Vale), 60 neue Karten, eigene Bilder, Klänge, Musik, Schriften und ein Neon-Look. Es ist das Standardspiel des Servers.
- Ein Bildschirm „Spiele“: Spiel wählen, Bild-, Klang- und Musiksets, ein eigenes Spiel aus einer .cardpack-Datei hinzufügen (auch im Browser), heruntergeladene löschen.
- Im direkten Spiel mit Codes kann dir ein Freund ein fehlendes Spiel schicken: Zustimmung, Übertragung mit Fortschritt, Integritätsprüfung.
- Mehrere Spielserver in den Einstellungen, jeder mit eigener Anmeldung und eigenen Freunden. Eine Anmeldung am selben Konto anderswo beendet die alte Sitzung („Du hast dich auf einem anderen Gerät angemeldet“).
- Der Server stellt Spiele bereit: Warteschlangen, Ränge und Arena je Spiel; ein Freundschaftsspiel auf dem eigenen Spiel eines Freundes, nach Zustimmung heruntergeladen.
- Eine Prüfung der Android-Signatur: python3 tools/android_keystore_check.py öffnet eine Seite, die die GitHub-Secrets prüft und einen neuen Schlüssel erstellt.

### Geändert
- Die Engine weiß nichts mehr über Hearthstone: Das ganze Spiel — Regeln, Karten, ihre Logik in einem kleinen Lua, Texte, Bilder, Klänge, Ränge, Timer — steckt in einem .cardpack. Classic 2014 ist jetzt so ein Paket und wurde an 7833 aufgezeichneten Partien geprüft: Die Ergebnisse stimmen bitgenau.
- Das Protokoll des direkten Spiels ist Version 3: Ältere Versionen können nicht mit dieser spielen.

## [0.27.1] - 2026-10-15

### Behoben
- Die Builds für Windows und Linux starten wieder: Das Regelmodul liegt jetzt neben dem Spiel. Windows ist ein .zip (ClassicHS.exe mit der .dll daneben); im AppImage steckt es mit drin. Bilder der Dokumentation landen nicht mehr im Spiel.

## [0.27.0] - 2026-10-15

### Hinzugefügt
- Spielserver: eine neue Lobby im Stil des Spiels — Deckboxen mit Helden, ein Schalter Normal/Gewertet, die Rangmedaille mit Sternen, ein großer Spielen-Knopf; die Arena mit Eintrittskarte, großen Heldenporträts, dem Draft und dem Lauf bis 12 Siege.
- Die Anmeldung am Server wird gespeichert: Das Spiel meldet sich beim Start selbst an. Solange du angemeldet bist, gibt es auf jedem Bildschirm einen Freunde-Knopf: wer online ist, sucht oder spielt, Anfragen, Chatfenster über dem Spiel und Einladungen, die du überall annehmen kannst.
- Ein neuer Admin-Bereich für den Server: ein Live-Dashboard, ein Ereignisprotokoll mit Filtern (Anmeldungen, Nachrichten, Züge, Fehler), Partien mit ihren Zügen in Echtzeit, Konten, Unterhaltungen; dunkles und helles Design.

### Geändert
- Alle Spielregeln stecken jetzt in einem Rust-Modul: Es läuft im Spiel auf jeder Plattform (im Browser als WebAssembly) und auf dem Server; das Spielfenster zeichnet nur noch. Die Regeln wurden an 7833 aufgezeichneten Partien geprüft: Die Ergebnisse stimmen mit der alten Engine bitgenau überein.
- Spiele über den Server: Der Server führt die Partie und schickt jedem nur, was er sehen darf — die verdeckten Karten des Gegners erreichen deinen Computer nie. Der Zugtimer läuft auf dem Server; nach einem Verbindungsabbruch kannst du in die Partie zurückkehren.
- Direktes Spiel mit Codes: Beide Spiele prüfen jeden Zug; weichen sie ab, endet die Partie für beide mit der Meldung „Hier stimmt etwas nicht“ (niemand wird gesperrt). Ältere Versionen können nicht mit dieser spielen.

## [0.26.1] - 2026-10-15

### Behoben
- In der heruntergeladenen Version für Windows, macOS, Linux und Android funktioniert „Online-Spiel“ jetzt: Dort kannst du über einen Spielserver spielen. Das direkte Spiel mit Codes gibt es weiterhin nur in der Browserversion.

## [0.26.0] - 2026-10-15

### Hinzugefügt
- Ein Spielserver (experimentell, optional): Online-Spiel → „Über einen Spielserver“. Ein Konto mit Passwort, normale und Ranglistenspiele (die 25 Ränge von 2014 und Legende, Sterne, jeden Monat eine neue Saison; eine versteckte Wertung findet einen gleich starken Gegner), die Arena bis 12 Siege oder 3 Niederlagen, Freunde per Tag, Nachrichten, Einladungen zu einem Freundschaftsspiel und Blockieren. Der Server prüft jeden Zug mit den Regeln des Spiels selbst. Die Serveradresse steht unter Einstellungen → „Spielserver“ (standardmäßig ws://localhost:7377). Der Server selbst (Rust, Ordner server/) wird nirgends gehostet: Du startest ihn selbst; jedes Release enthält Server-Builds für Windows, macOS und Linux. Das direkte Spiel mit Codes bleibt, wie es war.

## [0.25.1] - 2026-10-15

### Behoben
- Die Geheimnisse des Gegners stehen oben auf seinem Porträt, wie deine (vorher darunter).

## [0.25.0] - 2026-10-15

### Hinzugefügt
- Builds für alle Plattformen: Jede Version bekommt ein GitHub-Release mit dem Spiel für Windows (.exe), Linux (.AppImage), macOS (.zip), Android (.apk) und der Webversion (.zip). Die Website verlinkt es: „Spiel herunterladen“.

## [0.24.1] - 2026-10-12

### Geändert
- Basis-Decks sind aus den Decklisten verschwunden: Jede Klasse hat ein klassisches Deck. Ein Basis-Deck erscheint nur für eine Klasse ohne klassisches Deck (zurzeit keine). Unveränderte Basis-Decks werden einmal aus den gespeicherten Decks entfernt; geänderte bleiben.

## [0.24.0] - 2026-10-12

### Hinzugefügt
- Einstellungen → Musiksatz: generiert oder offen (CC0) — mittelalterliche Tavernenmusik von RandomMind: „Minstrel Dance“ im Menü, „The Old Tower Inn“, „King's Feast“ und „The Bard's Tale“ im Spiel. Die Klänge bleiben die generierten.

## [0.23.3] - 2026-10-12

### Geändert
- Der Mulligan wie im Original: Die gewählten Karten fliegen ins Deck, die neuen auf ihre Plätze und bleiben vor dir („Warte auf den Gegner…“); hat der Gegner gewählt, erscheint beim zweiten Spieler daneben die Münze, dann gehen alle Karten in derselben Reihenfolge auf die Hand, und erst danach wird die Karte des ersten Zuges gezogen. Die Hand unter dem Mulligan ist verborgen.
- Der Knopf des Decktrackers sitzt unter dem Menüknopf und verdeckt die Manakristalle des Gegners nicht mehr.

## [0.23.2] - 2026-10-12

### Geändert
- Eine spielbare Karte mit Combo leuchtet gelb statt grün, sobald in diesem Zug schon eine Karte gespielt wurde (die Combo wirkt).
- Die Münze kommt immer mit ihrer eigenen Animation — sie dreht sich mit goldenem Licht herein und geht auf die Hand —, auch wenn der Gegner den Mulligan später beendet hat, und bei beiden Spielern.

## [0.23.1] - 2026-10-12

### Behoben
- Der Knopf zum Stummschalten des Gegners zeigt den Zustand: „Stummschalten“, und „Stummschaltung aufheben“, solange der Gegner stumm ist.

## [0.23.0] - 2026-10-12

### Geändert
- Mulligan: Nach „Bestätigen“ kommen die neuen Karten sofort auf die Hand, ohne auf den Gegner zu warten, und nehmen die Plätze der ersetzten ein — die Hand behält die Reihenfolge des Mulligan-Bildschirms; dann „Warte auf den Gegner…“. Online bleibt alles synchron: Das Mischen beim Mulligan nutzt den eigenen Zufallsstrom jedes Spielers.
- Der Online-Mulligan-Timer hat keine Lunte: In den letzten 10 Sekunden stehen rote Zahlen unter „Bestätigen“.
- Worauf der Gegner zeigt, löscht dein eigenes Leuchten nicht mehr: Grün oder Gelb bleibt, außen ein leichter roter Ring.
- Eine wegen voller Hand verbrannte Karte brennt nur mit dem Shader, ohne aufsteigende Dreiecke.

## [0.22.0] - 2026-10-12

### Hinzugefügt
- Eine Befehlsreihe: Den nächsten Zug kannst du geben, ohne auf die Animation des letzten zu warten — Karte ausspielen, angreifen, Heldenfähigkeit, Zug beenden. Befehle warten in einer Reihe (gelb markiert) und werden nach den Animationen nacheinander ausgeführt; ob ein Befehl möglich ist, wird nach den bereits vorgemerkten geprüft. Wird ein Befehl unmöglich (der Zug ist vorbei), wird die Reihe mit einem Hinweis abgebrochen. Im Tutorial gibt es keine Reihe.

### Geändert
- Die Lunte des Zuges brennt ohne die gepunktete Ascheline dahinter.

## [0.21.1] - 2026-10-12

### Geändert
- Online-Spiel: Alles, worauf der Gegner zeigt, leuchtet rot — Diener, Helden, Heldenfähigkeiten, Waffen, Geheimnisse und die angehobene Karte in seiner Hand (vorher nur Diener, in Weiß).

## [0.21.0] - 2026-10-12

### Hinzugefügt
- Arena-Regeln: Vor den Helden wählt der Gastgeber für beide „Ein Deck für die ganze Arena“ oder „Ein neues Deck für jedes Spiel“; für das zweite gibt es die Einstellung „Spieler dürfen ihr Deck behalten, statt neu zu wählen“. Ist sie an, wählt nach jedem Spiel jeder „Neues Deck bauen“ oder „Mein Deck behalten“, und der Gegner sieht, dass der Spieler entscheidet. Der Gast wartet auf die Wahl und sieht die Regeln; während einer neuen Auswahl ist der Punktestand zu sehen.

### Geändert
- Arena: Legendäre Karten kommen doppelt so oft (2 % bei einer normalen Wahl, 8 % bei Wahl 1, 10, 20 und 30), epische anderthalbmal so oft (7,5 % und 27 %).

## [0.20.1] - 2026-10-12

### Geändert
- Die Bilder zum Spielergebnis sind komprimiert: Der Download ist wieder etwa 61 MB groß (64 MB in 0.20.0).

## [0.20.0] - 2026-10-12

### Hinzugefügt
- Die Arena mit einem Freund online: Online-Spiel → Arena. Jeder nimmt einen von drei Helden und baut 30 Karten wie in der Arena von 2014: drei Karten einer Seltenheit pro Wahl (Basis und Gewöhnlich zählen als eine), selten oder besser bei Wahl 1, 10, 20 und 30, Klassenkarten anderthalbmal so häufig, beliebig viele Kopien. Rechts die Deckliste, unten links die Manakurve, oben rechts der Fortschritt des Gegners (Held gewählt oder nicht, Karten, bereit; nie der Held oder die Karten). Wenn beide „Bereit“ drücken, beginnt eine Serie bis drei Siege; nach jedem Spiel die Lobby mit dem Punktestand; die Arena kann jederzeit aufgegeben oder verlassen werden.
- Das Ergebnis eines Spiels aus deiner Sicht — Sieg!, Niederlage oder Unentschieden — über einem halbtransparenten Bild dazu (online stand vorher „Spieler N gewinnt“).

### Geprüft
- Unentschieden: Ein Höllenfeuer, das beide Helden tötet, ergibt ein Unentschieden, und beide Helden zerspringen.

## [0.19.5] - 2026-10-12

### Behoben
- Website: Der Abschnitt zum offenen Quellcode zeigte „{tests}“ statt der Zahl der Tests.

## [0.19.4] - 2026-10-12

### Hinzugefügt
- Ein Link zur Website in Telegram, WhatsApp, Discord, Slack und anderen Messengern zeigt eine Vorschau mit dem Haupt-Bildschirmfoto des Spiels (ein Spiel), Titel und Beschreibung.

## [0.19.3] - 2026-10-12

### Hinzugefügt
- Website: die Spielversion und ein Block „Was ist neu“ (die letzten Einträge des Änderungsprotokolls in der Seitensprache), ein Abschnitt „Im Spiel“, Fragen und Antworten (Voraussetzungen, Handys, wo Decks liegen, offline spielen, als App installieren, was das Online-Spiel sendet, Fehler melden), ein Abschnitt zum offenen Quellcode; der Link zum Änderungsprotokoll öffnet die Seitensprache; auf dem Handy scrollt die Seite nicht mehr seitwärts.

## [0.19.2] - 2026-10-12

### Geändert
- Website und README entsprechen jetzt dem Spiel: Training mit Wahl von Deck und Bot-Held, zehn bekannte Classic-Decks, das Relais fürs Online-Spiel, Debug-Werkzeuge in den Einstellungen, Emotes in den Worten der Helden, Kartenbild-Sätze und Kartenrücken; die Online-Schritte nutzen die Knopfnamen des Spiels; veraltete Aussagen sind entfernt (gar keine Server, alle Bilder per Code gezeichnet).

## [0.19.1] - 2026-10-12

### Geändert
- Website: neue Bildschirmfotos (Verlauf nach Zügen, Decktracker, Lektionen vor Missionen, Debug-Werkzeuge; die russische Seite zeigt russische Bilder), Texte für den heutigen Stand des Spiels und die Downloadgröße (etwa 61 MB). Auf dem Handy vergrößert ein Tippen eine Karte im Fächer, Doppeltippen dreht sie um.

## [0.19.0] - 2026-10-12

### Hinzugefügt
- Beim ersten Start fragt das Spiel nach der Sprache; die Sprache des Systems ist hervorgehoben.

## [0.18.5] - 2026-10-12

### Geändert
- Zufälliger Schaden an mehreren Zielen (Arkane Geschosse, Rachsüchtiger Zorn, Verrückter Bomber, Mehrfachschuss, Gespaltener Blitz usw.) fliegt Geschoss für Geschoss; die Lebenszahl des Ziels sinkt mit jedem Treffer.

## [0.18.4] - 2026-10-12

### Hinzugefügt
- Unangreifbar: der Diener ist von schimmerndem goldenem Dunst umhüllt, und das Wort hat sein Erklärfenster (Zauber und Heldenfähigkeiten können ihn nicht als Ziel wählen).

## [0.18.3] - 2026-10-12

### Hinzugefügt
- Verbrannte Karten (volle Hand) und Erschöpfungsschaden erscheinen im Verlauf links: eine eigene Kachel mit Bild und Erklärung beim Zeigen.

### Behoben
- Tutorial: Lehrensucher Cho kann nicht angegriffen werden, solange er Diener hat.

## [0.18.2] - 2026-10-12

### Geändert
- Die Sprachausgabe ist entfernt: das Spiel liest Namen und Emotes nicht mehr vor; die Einstellungen Stimme und Sprachausgabe sind weg. Sätze der Helden erscheinen als Text in Sprechblasen mit Spitze zum Helden.

### Behoben
- Ein angehaktes Feld verlor unter der Maus seinen Hintergrund.

## [0.18.1] - 2026-10-12

### Hinzugefügt
- Szeneneditor: Zonen für Geheimnisse und Waffe, die Wahl, wer zuerst am Zug ist, und Spielsteine in der Kartenliste.

## [0.18.0] - 2026-10-12

### Geändert
- Die Debug-Werkzeuge sind in die Einstellungen gezogen und ein Bildschirm mit Reitern: „Szene“ (eine Szene mit der Maus bauen: Helden, Mana, Schaden, Rüstung, Hand, Spielfeld, Deck; daneben das JSON; der Modus als Optionsfelder), „Interaktionstest“ (fertige Szenarien für jede der 534 Karten, 1108 insgesamt: Karte und Szenario wählen, und es läuft in einem echten Spiel mit allen Effekten und Klängen), „Kartentest“ und „Effekttest“.

## [0.17.1] - 2026-10-12

### Hinzugefügt
- Bei einer Niederlage zerspringt das Heldenporträt in Splitter.
- Blitz- und Giftzeichen stehen still und blitzen mit leisem Klang auf, wenn ihr Effekt auslöst.

### Behoben
- Tutorial: „Nächste Mission“ öffnet die Erklärungen als eigenen Bildschirm; der Belohnungsbildschirm blockiert nicht mehr.

## [0.17.0] - 2026-10-12

### Hinzugefügt
- Der Zugverlauf links ist nach Zügen getrennt („Zug N“ in der Farbe des Spielers); beim Zeigen auf einen Zug sieht man, was er bewirkte und bei wem: Schaden, Heilung, Stärkungen, Einfrieren, Stille, Tode, Herbeirufungen, angelegte Waffen sowie ausgelöste Kampfschreie und Todesröcheln. Verdeckte Karten des Gegners bleiben verdeckt.
- Der Decktracker hat einen eigenen Knopf neben dem Menü: „Dein Deck“ mit Kartenbildern, ×2, abgedunkelten verbrauchten Karten und der Ziehchance jeder Karte; „Vom Gegner gespielt“, eine wachsende Liste mit ×2.

## [0.16.2] - 2026-10-12

### Behoben
- Tutorial: nach einem Sieg öffnete „Nächste Mission“ die Erklärungen unter dem Belohnungsbildschirm, und der Bildschirm blockierte.

## [0.16.1] - 2026-10-12

### Hinzugefügt
- Unter „Zug beenden“: die Spielzeit und, im Online-Spiel, die verbleibende Zugzeit.
- Alles auf dem Tisch leuchtet unter der Maus; eine Waffe dreht sich um, wenn ihr Held nicht am Zug ist.
- Diener und Helden sprechen ihre Sätze (beim Ausspielen, Angriff, Tod, Emotes, zu Spielbeginn, beim Aufgeben), wenn es eine Aufnahme gibt; Helden-Emotes in eigenen Worten.

### Geändert
- Die Zündschnur des Timers ist eine gedrehte Schnur mit glühender Glut, Funken und Rauch.
- Eine verbrannte Karte brennt von den Rändern her mit glühender Kante weg.
- Ein Treffer am Helden: größere Schadenszahl; über 5 Schaden wackelt es stärker mit schwerem Klang.
- Ein Held, der angreifen kann, leuchtet heller.

## [0.16.0] - 2026-10-11

### Hinzugefügt
- Hauptmenü: Spielen öffnet ein Untermenü mit Online-Spiel, Training und Tutorial.
- Training in Schritten: ein Deck aus einer Liste mit Heldenporträts wählen (oder zu den Decks gehen), dann den Gegner aus einem 3×3-Raster, dann Spielen.
- Online-Spiel in Schritten: Name, Deck, Spiel erstellen oder beitreten; neben den Codes steht ein Kopieren-Knopf.
- Tutorial: Missionen mit den Porträts der Bosse; vor jeder Mission bebilderte Erklärungen der neuen Begriffe (Kartenteile, Kampf, Mana, Zauber, Kampfschrei, Spott, Ansturm, Todesröcheln, Heldenfähigkeit, Einfrieren, Waffen).
- Sammlung und Decks auf einem Bildschirm: links alle Karten mit Klassenreitern, Filtern nach Typ, Kosten, Seltenheit und Suche; rechts die Decks mit Kopieren, Exportieren und Löschen; ein Deck wird am selben Ort bearbeitet.

### Behoben
- Online-Spiel: ein TURN-Relais für Netze ohne direkten Weg; der Gast wartet bis zu 4 Minuten auf die Antwort des Gastgebers und erneuert die ganze Zeit die Verbindungskandidaten (vorher gab der Browser nach wenigen Sekunden auf).

## [0.15.3] - 2026-10-11

### Hinzugefügt
- Der Ladebildschirm zeigt die Version des Spiels.

## [0.15.2] - 2026-10-11

### Geändert
- Klassenembleme sind schlicht und flach; das Schwert am Angriffsstein ist kürzer, zeigt nach rechts oben, der Griff ist links unten zu sehen; der Blitz unter dem Porträt ist halb so groß; die Giftflasche ist grün, kleiner und ruhig.
- Stille: leuchtende rosa Bänder winden sich um das Porträt.
- Todesröcheln: das Schädelzeichen wächst aus dem Diener und steigt auf.
- Ein Diener mit Kampfschrei nimmt erst seinen Platz ein, dann geht der Pfeil zum Ziel von ihm aus; Rechtsklick oder der Pfeil zurück in die Hand bricht ab, die Karte kehrt auf die Hand zurück.

### Behoben
- Die Funken von Zauberschaden blieben manchmal stehen.

## [0.15.1] - 2026-10-11

### Geändert
- Die Steine für Mana, Leben, Angriff, Rüstung und Haltbarkeit sind kleiner und in der Mitte schlicht, damit die Zahlen besser lesbar sind; die Zeichen unter dem Porträt sind kleiner.

## [0.15.0] - 2026-10-11

### Hinzugefügt
- Gemalte Oberflächenbilder: Manakristall, Lebenstropfen, Angriffsstein mit Schwert, Rüstungs- und Haltbarkeitsschilde, Spott-Schild, Totenkopf mit Knochen, Giftflasche, Blitz, Klassenembleme, ein Bild für Erschöpfung.
- Giftige Diener (Kaiserkobra, Geduldige Attentäterin) tragen eine Giftflasche.
- Ein Schlüsselwort-Fenster für Wutanfall.
- Die Karte eines zum Schweigen gebrachten Dieners zeigt beim Zeigen ihren Text rot durchgestrichen.
- Überladung ist sofort sichtbar: orange Schlösser über den Kristallen für den nächsten Zug; ein gesperrter Kristall zeigt ein Schloss statt eines Kreuzes.
- Eine Karte, die eine Karte auf dem Tisch erschafft (Erzmagier Antonidas, Ysera), fliegt von ihr in die Hand.

### Geändert
- Das Leuchten (spielbar, gewählt, Ziel) liegt immer außerhalb aller Effekte einer Karte.
- Windzorn: Böen auf einer geneigten Bahn, hinter und vor der Karte.
- Verstohlenheit: ein Dunst, durch den das Bild schwach scheint; Eingefroren: eine Reifschicht und ein eisiger Rand.
- Geheimnisse am Heldenporträt sind rund: lila beim Magier, grün beim Jäger, gelb beim Paladin.
- Seltenheitssteine sind rund, mit Schatten und Glanzlicht.
- Der Drache eines legendären Dieners umfasst nur den oberen Teil des Ovals.

## [0.14.1] - 2026-10-11

### Geändert
- Der Drache eines legendären Dieners auf dem Tisch windet sich um das Oval des Porträts.

### Behoben
- Im Browser fügte das erste Cmd/Strg+V nichts statt des kopierten Codes ein (Code eines Freundes, Deckimport).
- Online-Spiel: die Zeit, in der ein Tab verborgen war, bricht das Warten auf die Verbindung nicht mehr ab.
- Eine Handkarte lässt sich unter der angehobenen Karte greifen, wo sie lag.
- Schlüsselwort-Fenster erscheinen wieder beim Zeigen auf eine Handkarte.

## [0.14.0] - 2026-10-11

### Hinzugefügt
- 10 fertige klassische Decks im Deckmenü: Control Warrior, Midrange Shaman, Midrange Druid, Control Priest, Miracle Rogue, Midrange Paladin, Handlock, Freeze Mage, Midrange Hunter, Zoolock. Spieler mit gespeicherten Decks erhalten sie einmal.

## [0.13.0] - 2026-10-11

### Hinzugefügt
- Mulligan: ersetzte Karten fliegen ins Deck, neue an ihre Plätze, die Münze dreht sich mit goldenem Licht herein, dann geht die ganze Hand nach unten. Zum Austausch markierte Karten tragen ein rotes Siegel mit weißem Kreuz.
- Erschöpfung: eine dunkle Karte mit Schädel und Schaden fliegt aus dem leeren Deck in den Helden.
- Eine verbrannte Karte (volle Hand) wird gezeigt und geht in Flammen auf.
- Zeigt die Maus auf ein Deck, sieht man auch die Kartenzahl auf der Hand dieses Spielers.

### Geändert
- Das Mana, das die Karte unter der Maus kosten würde, pulsiert deutlich, wenn es reicht.
- Das Leuchten spielbarer Karten und Schaltflächen ist schmaler und am Rand heller.

## [0.12.2] - 2026-10-11

### Geändert
- Spielbare Karten, Diener, die Heldenfähigkeit und die Schaltfläche „Zug beenden“ haben ein weiches, pulsierendes Leuchten statt eines Umrisses.

## [0.12.1] - 2026-10-11

### Hinzugefügt
- Zeigt die Maus auf eine Handkarte, blinken die Manakristalle, die sie kosten würde, wenn sie spielbar ist.

## [0.12.0] - 2026-10-11

### Hinzugefügt
- Effekte auf dem Tisch: Zauber, Kampfschreie, Todesröcheln und Effekte zu Beginn und Ende des Zuges schicken Geschosse von ihrer Quelle zu jedem Ziel. Beim Treffer zeigt jeder Diener und Held, was mit ihm geschah: eine Explosion bei Schaden, Funken bei Heilung, Pfeile bei Stärkung oder Schwächung, ein Aufblitzen bei einem neuen Schlüsselwort, Eis, einen Ring der Stille, Rauch beim Verwandeln, ein Portal beim Herbeirufen, einen Schädel beim Todesröcheln, ein Aufleuchten beim Kampfschrei, einen Wirbel bei Kontrollwechsel, einen Schild bei Rüstung.
- Geänderte Zahlen auf Karten wachsen kurz mit ihrem Stein.
- Das Volk einer Karte (Wildtier, Dämon, Drache, Murloc, Mech, Totem, Pirat, Untoter) auf einer Plakette unten auf der Karte.
- Ein immuner Diener leuchtet weiß, Funken drehen sich um ihn.

### Geändert
- Der Spott-Schild folgt dem Umriss des Porträts.
- „Ihr seid am Zug“ erscheint nach den Effekten am Zugende.

## [0.11.0] - 2026-10-11

### Hinzugefügt
- Sechs Kartenrücken zur Wahl in den Einstellungen: Klassisch, Horde, Druide, Arkan, Gold, Nacht.
- Effektlabor im Debug-Tisch: jede Karte auf dem Tisch und auf der Hand mit ihren kleinen Fenstern; Schlüsselwörter, Stärkungen, Schwächungen, Auren, Schaden, Stille, Schlaf, Kostenänderungen und Leuchten lassen sich in jeder der 8 Sprachen ein- und ausschalten.

### Geändert
- Der Tisch ändert sich im Moment des Treffers: Zahlen, Schilde und Tode erscheinen, wenn der Angreifer sein Ziel berührt oder das Geschoss des Zaubers ankommt, nicht vorher. Ein sterbender Diener verblasst mit seinen letzten Zahlen.

### Behoben
- In der Webversion stand über dem Menütitel ein weißes Rechteck statt des Drachen.
- Die Karten auf der Seite des Spiels zeichnet das Spiel selbst; sie sehen aus wie im Spiel.

## [0.10.0] - 2026-10-11

### Hinzugefügt
- Jede Karte hat jetzt ihr eigenes generiertes Bild.
- Der Kartentext ist für jede Karte in jeder Sprache von Hand gesetzt: Zeilen, Schriftgröße und Position. Eine Prüfung stellt sicher, dass kein Text über den Rahmen oder auf die Steine ragt; die Zeilen sind ausgewogen, Zahlen bleiben bei ihrem Wort, Schlüsselwörter werden nicht getrennt.
- Kartenlabor (im Debug-Tisch): eine Karte in allen 8 Sprachen zugleich mit ihren Rahmen und einer Liste der Probleme; Größen, Position und Zeilen lassen sich ändern und speichern.
- Diener zeigen ihre Änderungen in kleinen Fenstern: Stärkungen mit der Karte, die sie gab, Auren, gesetzte Werte, erhaltene Schlüsselwörter, Eingefroren, Zum Schweigen gebracht. Schlüsselwort-Fenster auch in der Sammlung und beim Deckbau.
- Legendäre Karten: ein gerader goldener Drachenfries entlang der Oberkante der Karte.
- Der Ladebildschirm im aktuellen Menü-Aussehen.

### Geändert
- Das Schwert hinter dem Angriffsstein ragt nach oben links über den Kartenrand hinaus, weg vom Text.
- Stärkerer Kontrast der Zahlen auf den Karten, vor allem bei gestärkten und beschädigten Werten.

### Behoben
- Der französische Text einiger Karten zeigte „|4(point,points)“ statt „point“ oder „points“.
- Auf der Seite des Spiels ist der letzte Buchstabe des Titels nicht mehr abgeschnitten.

## [0.9.0] - 2026-10-12

### Hinzugefügt
- Hauptmenü: ein generierter Tavernenhintergrund mit langsamem Zoom, fliegende Funken, ein goldener Vektortitel mit Drache und laufendem Glanzlicht, die Schaltflächen erscheinen nacheinander.
- Generierte Hintergründe: Das Match wird auf einem steinernen Spielfeld auf einem Tavernentisch gespielt, Deckauswahl und Sammlung befinden sich in einer Tavernenbibliothek, die übrigen Bildschirme in einer abgedunkelten Taverne.
- Schrift Alegreya für die Oberfläche (Lateinisch, Kyrillisch, Griechisch) und hölzerne Schaltflächen im Tavernenstil mit abgerundeten Ecken und goldenem Rahmen; abgerundete Eingabefelder, goldene Schieberegler.
- Kartentexte passen immer in den Rahmen: Die Schriftgröße wird für jede Karte in jeder Sprache durch Messen angepasst. Schlüsselwörter in Fettschrift.
- Erklärungsfelder zu Schlüsselwörtern neben der vergrößerten Karte.
- Ein Schwert hinter dem Angriffsstein, ein kompakter generierter Drache auf legendären Karten.
- Die Heldenfähigkeit dreht sich nach dem Einsatz um; die Schaltfläche „Zug beenden“ leuchtet grün, wenn keine Züge mehr möglich sind.
- Seltenheitsfilter in der Sammlung und beim Deckbau.
- Decklisten wie im Original: ein Streifen mit dem Heldenporträt hinter dem Decknamen, ein Streifen mit dem Kartenbild in der Kartenliste des Decks, die Kosten auf einem Kristall, die Deckfüllung als Balken.
- Das Änderungsprotokoll öffnet sich in der Sprache des Spiels.
- Das Spiel lässt sich als App installieren (PWA) und nach dem ersten Laden offline spielen.
- Auf der Spielseite sind die Screenshots auf Englisch.

### Behoben
- Wiederholte oder zu häufige Absichten des Gegners belasten das Spielfeld nicht mehr; die Pop-up-Karte des Verlaufs wird nicht bei jeder Mausbewegung neu erstellt; die Mulligan-Bestätigung weicht dem Timer und einem Verbindungsabbruch; eine gezogene Karte bleibt über dem Spielfeld.

## [0.8.1] - 2026-10-11

### Behoben (nach Review)
- Im Netzwerkspiel konnte der Timer einen neuen Zug selbst beenden, während die Animation des gegnerischen Zugs noch lief.
- Ein Rechtsklick während des Ziehens einer Karte bricht das Ziehen fehlerfrei ab.
- Handkarten werden nicht mehr über den Einstellungen, dem Menü, dem Mulligan und dem Spielende-Bildschirm gezeichnet.
- Ein auf die Hand zurückgeholter oder verwandelter Diener ändert sich an Ort und Stelle, statt zu „sterben“ und als neue Karte aus dem Deck zu erscheinen.

## [0.8.0] - 2026-10-11

### Hinzugefügt
- Spieltisch wie im Original: ovale Diener mit Angriffsstein und Lebenstropfen, steinerner Spott-Schild, goldener Drache über legendären Dienern, Kartenrahmen mit Namensband und Pergament, Heldenporträts im Bogen mit Klassenwappen.
- Animierte Effekte auf dem Tisch: Windzorn, Gottesschild, Verstohlenheit, Einfrieren, Schlaf, Auslöser, Todesröcheln, Auren, Raserei, Zauberschaden, Stille.
- Karten ziehen per Drag-and-drop: Die Karte folgt dem Cursor, Diener rücken für die Einfügestelle auseinander, gebogene Pfeile für Zauber, Angriffe und Heldenfähigkeit. Auswahl per Klick funktioniert weiterhin.
- Animationen: Karte aus dem Deck ziehen, Ausspielen (die Karte des Gegners dreht sich in der Mitte um), Flug von Zaubern, Angriff von Dienern und Helden, Heldenfähigkeit, Tod, Rückkehr auf die Hand, Mulligan, Aufdecken eines Geheimnisses, Banner „Du bist dran“, Sprüche mit „sprechendem“ Helden. Der Bot wartet das Ende der Animationen ab.
- Fächerförmige Hand: Die Karte unter dem Cursor hebt sich an und wird größer.
- Deck neben dem Helden: Dicke nach Kartenzahl, genaue Zahl beim Darüberfahren.
- Zahnrad-Menü oben rechts: Verlauf, Decktracker, Einstellungen, Aufgeben. Emotes per Rechtsklick auf den eigenen Helden, „Stummschalten“ auf dem gegnerischen Helden.
- Verlaufsleiste links: Bilder der gespielten Karten, beim Darüberfahren die Karte, per Klick der Textverlauf.
- Im Netzwerkspiel ist zu sehen, worauf der Gegner schaut: angehobene Karte in seiner Hand, sein roter Pfeil, Hervorhebung des Dieners.
- Kartenbilder: generierte Illustrationen (lokaler Codex), Originalgrafik (nur für das lokale Spiel) und eigene Sets – jeder Ordner in `art/`; Auswahl in den Einstellungen. Wo es kein Bild gibt, wird gezeichnete Grafik verwendet, für jede Karte eine eigene.
- Einstellung der Animationsgeschwindigkeit: von normal bis 4-fach schneller.
- Standarddeck für jeden Helden beim ersten Start.
- Klassensymbole in der Sammlung, bei der Auswahl von Held und Gegner; Kostenfilter als Manakristalle.
- Spielseite in 8 Sprachen, mit Kartenbildern, Heldenporträts, Kartenfächer, Funken und Zählern.

### Geändert
- Neue Musik im Taverne-Stil: gezupfte Laute und Harfe, Flöte, Pad, Bass, Tamburin und Shaker, Echo und Hall. Das Menü hat einen ruhigen Walzer, im Kampf laufen drei verschiedene Stücke von 60–90 Sekunden. Jedes Match beginnt mit einem anderen Stück als das letzte, nach dem Ende eines Stücks folgt das nächste.
- Manakristalle statt des Textes „Mana 3/5“.

## [0.7.0] - 2026-10-11

### Hinzugefügt
- Spielseite auf GitHub Pages: https://pycz2.github.io/classichs/ – animierter Kopfbereich, Funktionen, Screenshot-Galerie, Russisch und Englisch; das Spiel lässt sich direkt auf der Seite starten.
- `README.md` mit Screenshots, Funktionen, Build und Projektaufbau.
- `tools/build_site.sh`: Build der Website und Veröffentlichung im Branch `gh-pages`.

### Geändert
- Das Beispiel auf dem Debug-Tisch ist eine Schaufensterposition: Geheimnis, Waffe, Spott, legendäre Diener, volle Hand.
- Die russischen Sprüche des Bosses der ersten Mission verwenden den offiziellen Namen „Hogger“.

### Behoben
- Zeichen, die in der Schrift fehlen, wurden als Quadrate angezeigt: Die Symbole der Diener (Todesröcheln, Auslöser, Stille) sind jetzt Vektorgrafiken, der Pfeil ist ASCII. Ein Test prüft, dass die Schrift jedes Zeichen der Oberfläche und der Übersetzungen enthält.

## [0.6.0] - 2026-10-11

### Hinzugefügt
- Oberfläche in 8 Sprachen: English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski. Standardsprache ist die Systemsprache; der Sprachwechsel in den Einstellungen wirkt sofort, ohne Neustart.
- Einstellungsbildschirm (aus dem Menü und aus dem Match): Sprache, Lautstärke von Musik, Geräuschen und Stimme, Sprachausgabe, Bildschirmwackeln, Vollbild, Spielername.
- Vektorgrafik für jede Karte, jeden Helden und jede Heldenfähigkeit: Motiv nach Name, Volk, Typ und Klasse (Feuer, Eis, Yeti, Schaf, Murloc, Waffe und andere).
- Geräusche für Ereignisse auf dem Tisch und zwei Melodien (Menü und Kampf); alle Geräusche sind synthetisiert, ohne externe Dateien.
- Sprachausgabe mit der Systemstimme in der Sprache der Oberfläche: Namen legendärer Diener und neuer Helden, Emotes, Sprüche der Tutorial-Bosse.
- Änderungsprotokoll: Ein Klick auf die Version in der Ecke des Menüs öffnet den gesamten Änderungsverlauf des Spiels.
- Decktracker im Match: das eigene Deck, verbleibende Karten mit der Wahrscheinlichkeit, jede als Nächste zu ziehen, vom Gegner gespielte Karten. Jede Ansicht lässt sich ausblenden; die Auswahl wird gespeichert.
- Zugtimer im Netzwerkspiel: 75 Sekunden, in den letzten 15 Sekunden brennt die Lunte; ist die Zeit abgelaufen, endet der Zug von selbst.

### Geändert
- Der Zugverlauf markiert den Zugbeginn anhand des Ereignisses, nicht anhand des Textes; das Verlaufspanel springt nicht nach unten, während der Spieler alte Einträge liest.
- Gründe für Desynchronisation und der Standard-Spielername werden übersetzt.

### Behoben
- Die Schaltfläche „Aufgeben“ wurde nach dem Spielende nicht zu „Menü“.

### Behoben (nach Review)
- Der Zugverlauf zeigt nach dem Öffnen neue Züge an.
- Der Sprachwechsel im Match ändert auch die Überschriften von Decktracker und Verlauf, den Namen des Bots und geöffnete Fenster.
- Lange Kartentexte ragen nicht mehr über den Rahmen hinaus.

## [0.5.0] - 2026-10-11

### Hinzugefügt
- Tutorial: sechs Missionen mit Jaina Prachtmeer wie im Original – Hogger, Millhaus Manasturm, Lehrensucher Cho, König Mukla, Hemet Nesingwary, Illidan Sturmgrimm.
- Hinweise Schritt für Schritt, Sprüche der Bosse, Regeln der ersten Missionen (man kann nicht verlieren, man kann den Zug nicht mit ungenutztem Mana oder Angriff beenden), die Heldenfähigkeit wird in der fünften Mission freigeschaltet.
- Karten der Tutorial-Bosse: Hogger ZERQUETSCHT!, Fass, Stampfen, Der Wille Muklas, Transzendenz, Flammen von Azzinoth, Flammenexplosion und andere.
- Belohnungsbildschirm nach dem Sieg; der Tutorial-Fortschritt wird gespeichert, abgeschlossene Missionen können erneut gespielt werden.

## [0.4.0] - 2026-10-11

### Hinzugefügt
- Netzwerkspiel im Browser ohne eigenen Server: WebRTC direkt zwischen den Browsern, öffentlicher STUN von Google. Der Gastgeber erstellt einen Einladungscode, der Gast antwortet mit einem Antwortcode; die Codes werden über einen beliebigen Messenger übertragen.
- Synchronisation des Matches: Beide Seiten prüfen den Spielzustand nach jedem Zug; bei Abweichung, falscher Spielversion oder Verbindungsabbruch wird eine verständliche Meldung angezeigt.
- Spielername (für den Gegner sichtbar), 6 Emotes und die Schaltfläche „Gegner stummschalten“.

### Behoben (nach Review)
- Den Mulligan im Netzwerkspiel wählen beide Spieler gleichzeitig.
- Zuverlässigere Verbindung über verschiedene Netzwerke: Das Spiel wartet, bis der Browser die externe Adresse findet; es gibt ein Verbindungs-Timeout mit Hinweis.
- Verständliche Meldungen: „Gegner hat das Spiel verlassen“, „andere Spielversion“, „unterschiedliche Kartendaten“, „Desynchronisation“.
- Emotes können nicht öfter als alle 1,5 Sekunden gesendet werden; „Stummschalten“ blendet ein angezeigtes Emote sofort aus.

## [0.3.0] - 2026-10-11

### Hinzugefügt
- Sammlung: alle 382 Karten, Seiten mit je 8 Karten, Klassen-Reiter, Kostenfilter, Suche, vergrößerte Karte beim Darüberfahren.
- Decks: unbegrenzte Anzahl, Erstellen, Bearbeiten, Kopieren, Löschen; Hearthstone-Regeln (30 Karten, 2 Kopien, 1 legendäre, nur eigene Klasse und neutrale Karten).
- Decks werden im Browser gespeichert und bleiben nach einem Neustart erhalten; eine beschädigte Datei geht nicht verloren, sondern wird in `decks.bad.json` abgelegt.
- Hearthstone-Deckcodes: Export im Classic-Format; Import von Codes der Formate Classic, Standard und Wild, auch von alten Decks aus den Jahren 2014–2016 mit Originalkarten und von aus dem Client kopiertem Text.
- Training: Auswahl des eigenen Decks; ein unvollständiges Deck lässt sich nicht starten.

### Behoben (nach Review)
- Der Fehler beim Importieren eines Codes wird im Importfenster angezeigt.
- Ein Deck mit einer verschwundenen Karte lässt sich öffnen und bearbeiten; der Spieler erfährt, wenn die Deckdatei beschädigt war (die Kopie wird gespeichert).
- Es werden Deckcodes mit anderen Heldenbildern (Magni, Medivh usw.) und Codes aus Text mit einer Überschrift in der ersten Zeile importiert.
- Das Deck wird nach jeder Änderung gespeichert, nicht nur über die Schaltfläche „Done“.

## [0.2.0] - 2026-10-11

### Hinzugefügt
- Hauptmenü, Klassenauswahl für das Training, Standarddecks der neun Klassen.
- Spieltisch: Helden, Heldenfähigkeiten, Waffen, Geheimnisse, Tische, Hände, Mana; Mulligan, Wähle eine Karte, Auswahl bei Fährtenlesen, Spielende-Bildschirm.
- Mausbedienung: Karte → Variante → Platz auf dem Tisch → Ziel; Angriff; Heldenfähigkeit; Tooltip mit vergrößerter Karte.
- Einfache Effekte: aufsteigende Zahlen für Schaden und Heilung, Schatten des gestorbenen Dieners, Bildschirmwackeln bei starkem Schaden.
- Bot für das Training: probiert Aktionen an einer Kopie des Spiels durch und wählt die beste.
- Zugverlauf während des Matches: alle Züge von Anfang an, ohne Längenbegrenzung; fremde gezogene Karten sind verborgen.
- Debug-Tisch: Szenario in JSON, Kartensuche und Hinzufügen auf die Hand, den Tisch oder ins Deck; Spiel gegen den Bot oder für beide Seiten; Schaltfläche „Position → JSON“.

### Behoben (nach Review)
- Ein Diener lässt sich zwischen andere setzen, indem man auf den benachbarten Diener klickt.
- Der Verlauf zeigt dem Gegner keine durch Fährtenlesen abgeworfenen Karten.
- Der Debug-Tisch meldet falsche Feldtypen im Szenario und startet kein fehlerhaftes Match.
- Das Aufgeben des Matches erfordert eine Bestätigung.
- Der Bot denkt in großen Positionen schneller.

### Behoben
- Ein Geheimnis gilt als Zauber: Manawyrm, Antonidas, Wilder Pyromant, Goblinauktionator, Violette Ausbilderin und Manasüchtige sehen es; Gegenzauber negiert ein Geheimnis.
- Dunkler Wahnsinn: Der gestohlene Diener kann angreifen, auch wenn er im letzten Zug seines Besitzers angegriffen hat.
- Fährtenlesen wirft keine Karten ab, die der Spieler nicht gesehen hat.
- Mulligan: Das Ergebnis hängt nicht von der Reihenfolge ab, in der die Spieler ihre Auswahl bestätigt haben (wichtig für das Netzwerkspiel).
- Aufgeben ist jederzeit möglich, auch im Zug des Gegners und während des Mulligans.
- Szenarien speichern die Kosten der Handkarten, den Zustand des Helden und den Zähler der gespielten Diener; ein Fehler im Szenario ergibt eine Meldung statt eines Absturzes.
- Lichtbrut hängt nicht von der Reihenfolge der Auren ab; Verhüllen entfernt nicht die eigene Verstohlenheit des Dieners; Schlangenfalle löst bei vollem Tisch nicht aus.
- Eine ungültige Aktion (zum Beispiel aus dem Netzwerk) wird abgelehnt, ohne den Zustand zu ändern.

## [0.1.0] - 2026-10-11

### Hinzugefügt
- Gerüst des Godot-4.7-Projekts und Test-Runner.
- Daten von 382 Sammelkarten im Classic-Format (Juni 2014), Spielmarken und Tutorial-Karten in 14 Sprachen.
- Engine: Match-Start, Mulligan, Die Münze, Zug, Mana, Überladung, Erschöpfung, Verbrennen von Karten, Auftauen von Eingefroren.
- Engine: vollständiger Matchverlauf (`history`) – jede Aktion und alle ihre Ereignisse von Matchbeginn an.
- Engine: Ausspielen von Karten, Kriegsschrei, Combo, Wähle eine Karte, Geheimnisse, Waffen, Angriffe, Spott, Verstohlenheit, Windzorn, Heldenfähigkeit, Liste der erlaubten Aktionen.
- Engine: Szenarien – Aufbau jeder Position aus JSON und Speichern der aktuellen Position in JSON (Grundlage des Debug-Tisches).
- Karten: Heldenfähigkeiten aller 9 Klassen, INFERNO!, Gedankenstachel, Gedankenzersplitterung, Die Münze.
- Karten: neutrale Basic (43).
- Karten: neutrale Classic COMMON (40).
- Karten: neutrale Classic RARE (36).
- Karten: neutrale Classic EPIC (11).
- Karten: neutrale legendäre, Belohnungs- und Promokarten (27) und ihre Spielmarken: Banane, Traumkarten, Power Chord, Gelbin Mekkadrills Erfindungen, Heiltotem.
- Karten: Druide (25) und Varianten von Wähle eine Karte.
- Karten: Jäger (25), Jägergeheimnisse, Fährtenlesen.
- Karten: Magier (25), Magiergeheimnisse.
- Karten: Paladin (25), Paladingeheimnisse.
- Karten: Priester (25).
- Karten: Schurke (25), Combo.
- Karten: Schamane (25), Überladung.
- Karten: Hexenmeister (25), Lord Jaraxxus.
- Karten: Krieger (25). Alle 382 Sammelkarten des Classic-Formats sind umgesetzt.
- Vollständigkeitsprüfung: Jede Karte mit Effekt hat einen Hook; 1000 zufällige Matches ohne Fehler; die Engine läuft im Web-Build, der Hash stimmt mit dem nativen überein.
