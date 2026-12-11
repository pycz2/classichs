# Registro de cambios

Formato: [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/). Versiones: [SemVer](https://semver.org/lang/ru/).

## [Unreleased]

## [0.81.0] - 2026-12-11

### Añadido
- El hueco de un mazo vacío brilla: un magma naranja uniforme bajo una ligera bruma, un borde claro que tiembla y una luz suave que sale del hueco. El fuego se enciende despacio cuando se roba la última carta y se apaga cuando una carta vuelve al mazo.
- La velocidad de animación en los ajustes ahora también puede ser más lenta: 0,75x, 0,5x o 0,25x.

### Cambiado
- Los mazos están en sus huecos del borde derecho del tablero, en perspectiva, como en el original, y las cartas tienen las esquinas redondeadas.
- Una carta robada sale del hueco de espaldas a ti, se endereza sobre él y solo entonces vuela: la tuya se gira hacia ti por el camino, la del rival vuela hacia él bocabajo. Una carta que entra en un mazo hace lo mismo al revés, y la carta de fatiga también sale del hueco vacío.
- La mecha del turno es una cuerda pintada con sombra: sale de debajo de «Terminar turno» y arde hacia el botón, con una brasa encendida, una llama pequeña, chispas, humo y ceniza. Cuando el fuego llega al botón, suena un estallido, el botón se da la vuelta al turno del rival y el tablero se sacude, y con él las manchas de daño, los números emergentes y las cartas en vuelo.
- El escudo de la clase bajo el retrato del héroe está en un medallón redondo del color de la clase.
- «Terminar turno», el reloj y los mazos han subido para que el centro del botón quede en la línea de la mecha. Las dos barras de maná están alineadas, y el poder de héroe y el arma del rival quedan un poco más abajo.
- La pista del mazo muestra las cartas del mazo y de la mano con dos iconos pequeños con números en vez de palabras. Aparece antes: 0,2 segundos después de pasar el puntero por el mazo.
- Los reversos «Arcano», «Oro» y «Noche» ahora están pintados como los otros seis: una estrella en un anillo sobre morado, un sol sobre dorado, una luna creciente con estrellas sobre azul oscuro.
- Los cristales de maná de la partida son ahora imágenes al estilo de los iconos del juego: gemas azules hexagonales engastadas en bronce. Lleno, gastado, aún no ganado, bloqueado por sobrecarga, temporal (de la Moneda) y a punto de gastarse por la carta bajo el puntero, cada estado tiene su propio aspecto. Sobre los cristales que la sobrecarga bloqueará el próximo turno cuelga un pequeño candado, y el número de maná de al lado no cambia.
- Los niveles del bot están redibujados en bronce: un medallón del color del nivel con una, dos, tres o cuatro espadas y tantas gemas debajo. Las mismas imágenes están en los botones de nivel de la ventana «Añadir bots» de un torneo, con la etiqueta «Nivel» centrada encima. En Entrenamiento el título «Dificultad del bot» también está centrado sobre los botones de nivel.
- La lista de torneos y la cabecera de un torneo muestran el nuevo icono de torneo en lugar de la copa antigua.
- El cursor del juego está redibujado en el mismo estilo de bronce: una flecha oscura con borde de bronce, ámbar sobre los botones y con una carta mientras sostienes una, una mira de bronce con un punto verde y una señal roja de prohibido. La punta de la flecha y el centro de la mira señalan el mismo sitio que antes, y el interruptor «Cursor del sistema» funciona como siempre.

### Corregido
- Los emojis se ven en todas partes en el chat de torneos y en los mensajes privados. En la versión de navegador eran cuadraditos: un juego en el navegador no tiene las fuentes del sistema, y la fuente del juego no tenía emojis. Ahora el juego trae su propia fuente de emojis en color, así que se ven igual en el navegador y en la aplicación.
- En la versión de navegador, los emojis del selector del sistema (Ctrl+Cmd+Espacio en un Mac) ahora llegan a la línea del mensaje. Antes, el emoji elegido se perdía.

## [0.80.0] - 2026-12-10

### Cambiado
- Todos los iconos de la interfaz se han redibujado en un mismo estilo: bronce antiguo grabado con luz desde arriba a la izquierda, muchos con un detalle de color (esmalte rojo, azul o verde, una gema o un sello de lacre). Los botones del menú, las pestañas de modo, los filtros de la colección, los escudos de las clases, las estrellas de rango, los botones de repetición y los iconos de torneo tienen las nuevas imágenes.

## [0.79.0] - 2026-12-10

### Añadido
- Los códigos de mazo de las webs actuales ya se importan: el juego también reconoce las cartas antiguas por los números de sus reediciones posteriores (el set Core de 2021 y otros). Si una carta no está en la versión del juego elegida, el mensaje la nombra.
- Al exportar un mazo se copia, junto con el código, la lista del mazo en el idioma del juego, como en el original: nombre del mazo, clase, formato, versión y una línea por carta. La importación entiende ese texto.
- En el entrenamiento puedes elegir el mazo del bot: el básico, un mazo preparado al azar de su clase o de cualquier clase, o un mazo preparado concreto. En Estándar el bot solo usa mazos Estándar, y la elección se recuerda.
- Tu reverso ahora se guarda en el servidor, uno por cuenta; sin servidor se usa el de los ajustes del dispositivo. En una partida, el rival y los espectadores ven tus cartas con tu reverso, y las del rival con el suyo. Los ajustes muestran el reverso como imagen, con su nombre al pasar el puntero, y un clic abre una ventana con todos los reversos de esta versión.
- Un mazo puede tener su propio reverso y su propio retrato del héroe, con el botón junto al nombre del mazo. Los retratos (Medivh, Magni y otros) se eligen por clase cuando el juego tiene sus imágenes. Un mazo sin ellos usa los tuyos de siempre.
- El juego tiene su propio cursor, una flecha oscura con borde dorado. Se vuelve ámbar sobre un botón o una carta de la mano, un anillo dorado al elegir objetivo y un círculo rojo tachado sobre lo que no se puede elegir. El interruptor «Cursor del sistema» de los ajustes devuelve el cursor de siempre.
- Cada golpe muestra una mancha con el número sobre el esbirro o héroe herido. Todos los golpes de un mismo paso se ven a la vez, un golpe a un Escudo divino muestra 0, y un héroe con armadura muestra un solo número por todo el golpe. La curación se ve como un destello verde con «+N».
- La música de un legendario también suena cuando sale del mazo (Parches el Pirata tras un pirata, los esbirros con Reclutar). Las copias y las fichas no la tocan.
- Un paquete de medios puede variar según la versión del juego, así que cada versión suena como en su época: la frase antigua de Parches el Pirata antes de su debilitación, Maestra de dolor y Súcubo antes del cambio de 2019, las frases antiguas y nuevas de Eremita Cho y Secretista. Los rangos de novato 50–26, los rangos 25–1 y Leyenda muestran sus medallas reales cuando el paquete de medios las tiene.

### Cambiado
- Los mazos están en el borde derecho del tablero, en huecos del marco, como en el original: el del rival sobre «Terminar turno», el tuyo debajo. La carta se ve entera, de espaldas a ti, con una franja de grosor a la derecha que adelgaza al robar.
- Un esbirro con Grito de batalla que colocas y luego apuntas está en su sitio desde el principio, y su Grito de batalla sale de ahí. Antes volvía hacia la mano mientras se resolvía el Grito de batalla.
- En el móvil, los mazos de «Mis mazos» ya no tienen botones pequeños. Al tocar un mazo se abren debajo botones grandes «Editar», «Copiar», «Exportar código» y «Borrar».
- El bot ya no se rinde cuando ve que perderá el turno siguiente. Juega su turno hasta el final con Provocar, curación, armadura, eliminación de amenazas y sus propios ataques, y elige la jugada con la que aguanta más. Así juegan todos los niveles.
- En una partida en red, los dos jugadores ven el mismo tablero, igual que los espectadores y la repetición de la partida.
- Las partidas amistosas funcionan dentro de las versiones del juego: si tu amigo está en otra versión, el juego propone pasar a ella. Quien invita elige el modo (Estándar o Salvaje), y los mazos se eligen para ese modo.
- Los iconos se ven nítidos en cualquier pantalla: Retina, una ventana grande, 4K y el navegador. Antes se estiraban y se veían borrosos.
- El juego ajusta el nombre, el texto y la raza de cada carta al tamaño que tiene en pantalla: en la mano, en la Colección, ampliada. La letra es más grande en todos los idiomas, las líneas salen casi iguales y el texto ya no pisa las gemas.
- La imagen de una carta ahora se encuadra por separado para el historial de partidas, las listas de mazos, la imagen redonda de un jugador y la Clasificación. El selector de ventanas del Studio incluye estas ventanas.

### Corregido
- Un efecto ahora hace todo su daño antes de que muera nada. En las versiones del juego anteriores a junio de 2015, Flagelo mataba a un Gólem de la cosecha y luego golpeaba al Gólem dañado que dejaba; ahora ese gólem sobrevive. Disparo explosivo en esas versiones, Vagador Hierro Negro y Destrucción elemental funcionan igual.
- Con Cristalero Kangor en el tablero, el texto de los hechizos y del poder de héroe muestra la curación duplicada.
- Las sombras de esbirros, héroes, poder de héroe y arma quedan más cerca de ellos, y el ataque de una carta ya no se separa de la espada que tiene detrás cuando la carta se inclina. Los bordes de las ayudas de palabras clave ya no se cortan. Las cartas lanzadas al robarse y las cartas que pasan del mazo a la mano sin robar bajan el contador del mazo en su propio momento.
- Los retratos de héroes de la lista de mazos ya no desaparecen tras pasar mucho rato las páginas de la Colección.
- Los torneos de cualquier versión distinta de la predeterminada ahora ven los mazos de esa versión en vez de decir «no hay mazos». Las partidas de bots de los torneos se reparten las plazas de forma justa, así que un torneo pequeño ya no espera mientras uno grande ocupa todas las plazas.
- Enviar un informe de problema con un mensaje de voz ya no congela el juego: la grabación se prepara en segundo plano, con una barra de progreso mientras se prepara y se envía. La versión web vuelve a grabar el mensaje de voz.

## [0.78.1] - 2026-12-03

### Añadido
- La búsqueda de la Colección y del editor de mazos también encuentra cartas por raza y por palabra clave. Por ejemplo, «múrloc» muestra todos los múrlocs y «provocar» todas las cartas con Provocar. Los nombres valen en el idioma del juego y en inglés, sin importar mayúsculas ni tildes, y basta con parte de la palabra («murl», «deathr»).
- En la Arena, una carta de la lista del mazo se puede ver en grande con sus ayudas: pasa el puntero por encima o, en el móvil, mantén el dedo sobre ella. Funciona en la Arena local y en un servidor.
- Escudo divino es ahora una suave cúpula dorada sobre el esbirro; cuando un golpe quita el escudo, la cúpula destella y se deshace. Inmune rodea a un esbirro o héroe con un anillo plateado y azul con runas. Un esbirro herido con Enfurecer brilla en rojo por dentro, un esbirro con aura envía ondas de luz por la mesa, un esbirro latente queda sellado en ámbar oscuro y un héroe en Forma de las Sombras se cubre de humo violeta.
- Veneno e Inspirar tienen sus propias marcas. Un Último aliento dado por un hechizo (Espíritu ancestral, Alma del bosque) ahora también muestra la calavera.
- La copia de una carta con Eco en la mano se ve pálida y translúcida, como un fantasma. Mientras sostienes una carta con Hechizo doble, una copia translúcida ocupa su lugar en la mano, y la copia real aparece justo ahí.
- Al pasar el puntero por la Misión de un héroe, ambos jugadores ven su progreso y, en la Misión del pícaro, también las cartas más jugadas.
- Un torneo puede tener dos vetos, y entonces cada jugador lleva dos mazos más. El dado junto al nombre del torneo inventa un nombre con tres palabras inglesas al azar, y la hora de inicio ahora también se mueve de minuto en minuto.

### Cambiado
- Un mazo Salvaje está rodeado de hiedra pintada, con racimos de hojas en las esquinas y una sombra suave. Así se ven las filas de mazos, la cabecera del editor, las plantillas y los mazos en un servidor y en los torneos. En un servidor, mientras está elegido Estándar, los mazos Salvajes siguen visibles pero en gris, y la ayuda dice por qué.
- Las cartas tienen algo más de relieve: un grano de papel casi invisible bajo el texto, un ligero tejido de tela sobre el fondo de color, el nombre en una cinta desenrollada como un pergamino y marcos más finos y biselados alrededor de la imagen y de la carta. Los textos y los números se leen igual que antes, y una partida con cartas en la mano incluso va un poco más rápida.
- Todos los iconos de la interfaz tienen ahora relieve y una sombra suave. Las estrellas de rango son abultadas, y una estrella vacía parece un hueco tallado. Los modos de juego (Jugar y Arena, Informal y Clasificatoria, Estándar y Salvaje) se eligen con iconos con ayuda, y el elegido lleva un borde dorado.
- Las cartas que se transforman cada turno en la mano ya no tiemblan y se mecen despacio bajo un leve brillo irisado. Con «Efectos reducidos», todos los efectos nuevos de la mesa se dibujan sin animación.
- El texto de los hechizos y del poder de héroe muestra el daño y la curación tal como serán de verdad, contando Daño con hechizos y Profeta Velen, entre asteriscos como en el original.
- Un esbirro al que ordenas atacar, la carta que juegas y el poder de héroe dejan de brillar al instante, también en partidas de servidor. Un esbirro con Embestir que este turno solo puede atacar esbirros brilla en un verde un poco más claro.
- El mazo está recto en su ranura y adelgaza con cada carta robada. Las ventanas de las cartas ya no nombran la expansión.

### Corregido
- Robo de vida y Fuego Sagrado curan en el mismo momento en que hacen daño. Cambio de forma, Zarpa y Mordedura dan ataque y armadura a la vez, y el ataque del héroe ya no aparece antes que el efecto.
- Un personaje congelado en su propio turno cuando ya no podía atacar sigue congelado durante todo su turno siguiente.
- El botón de formato del editor de mazos muestra el formato del mazo. Los iconos de arriba del menú de juego del servidor ya no tapan la línea de debajo, y si una versión no tiene WebRTC, el motivo aparece bajo «Partida por código».

## [0.78.0] - 2026-12-03

### Añadido
- Un nuevo menú del juego, más corto e igual en todas las versiones: «Jugar» (un jugador: entrenamiento y tutorial; multijugador: en un servidor, partida por código, torneos), «Colección», «Clasificación», «Repeticiones», «Ajustes», «Salir del juego». Los menús, modos, servidores, amigos y filtros comparten un mismo juego de iconos dibujados, cada uno con su ayuda en el idioma del juego.
- Cada versión del juego tiene ahora el tutorial, con las mismas cartas que en Clásico. Donde eliges un mazo, también para un torneo o una partida amistosa, hay un botón «Colección» para crear o importar un mazo y volver. La invitación de un amigo espera mientras estás en la colección.
- Un mazo se crea ahora en formato Estándar o Salvaje y lo conserva. Un mazo Salvaje lleva un marco de enredaderas y no se puede elegir en una partida Estándar. Un mazo Estándar pasa a Salvaje con un botón y solo vuelve a Estándar si ninguna de sus cartas es Salvaje.
- Pantalla de versiones del juego: una estrella marca tus versiones favoritas, cada expansión tiene su propio fondo y una línea de tiempo arriba muestra todas las versiones. Elige dos versiones y pulsa «Ver las diferencias», o recorre pares vecinos en «Historial de cambios». Los filtros de cambios son casillas, con la opción lista «Solo cambios de juego».
- Cada versión del juego tiene su propia Arena: una partida en una versión ya no impide empezar la Arena en otra. Al elegir cartas se ven las mismas ayudas que en una partida, y la carta elegida vuela a la lista del mazo.
- Los torneos pertenecen a una versión del juego, y cada uno tiene un modo: Estándar, Salvaje o Arena. En un torneo de Arena nadie trae su mazo: jugadores y bots los forman con las reglas de la Arena antes de la primera ronda. Se pueden añadir bots de cualquier nivel mientras queden plazas.
- Cada jugador tiene una imagen, uno de los 20 héroes legendarios de Clásico (Leeroy, Ragnaros, Ysera y otros). Aparece en todas partes donde se muestra a un jugador, y se cambia en el panel de amigos. En una partida clasificatoria se ve el rango de los dos jugadores junto a sus nombres.
- Bajo tu etiqueta ves el emblema de tu rango, su número y estrellas de verdad, llenas y vacías. Tras una partida clasificatoria, una pantalla grande muestra la estrella ganada o perdida, o tu rango subiendo o bajando. Mientras se busca rival, un portal dorado gira alrededor de tu héroe y pasan nombres graciosos inventados, hasta que el tambor se detiene en el nombre del rival.
- La lista de amigos muestra quién está conectado y cuándo se conectaron los demás por última vez. También puedes escribir a un amigo desconectado, y lo leerá cuando entre.
- Nuevos reversos: seis comunes (Hogar, Runas, Dragón, Arboleda, Forja, Marea) y uno por cada expansión, cada uno con un gran emblema en relieve sobre un fondo tranquilo. En los ajustes, señala un reverso para verlo en grande (en el móvil, mantén el dedo sobre él).
- El tablero de una partida se elige al azar entre los de la época de la versión y de todas las anteriores. La música también, sin repetir el mismo tema dos veces seguidas.
- La imagen de una carta se puede encuadrar aparte para su fila en una lista de mazo, y la de un héroe para su retrato. El Estudio tiene un selector de ventana para ello.

### Cambiado
- La clasificación se rehace con las pestañas «Clasificatoria» y «Arena», y «Estándar» y «Salvaje» bajo «Clasificatoria». Ya no hay un «Top 100 Leyenda» aparte: los jugadores Leyenda van primero en la lista, y una línea marca dónde acaba la Leyenda.
- En la colección las flechas de página están a los lados de las cartas, y las páginas siguen de clase en clase hasta las cartas neutrales. Tipo, rareza y expansión se eligen en listas donde se pueden marcar varios.
- La pantalla del torneo está rehecha: iconos en pestañas, botones y reglas, el chat a la derecha del «Resumen» y una cuenta atrás hasta cada etapa. El panel de administración fija cuántas partidas de bots de torneo se juegan a la vez.
- Los botones «Amigos» e «Informar de un problema» están juntos en la esquina inferior izquierda de cada pantalla, y en una partida tu nombre aparece encima. Los botones de la pantalla de servidores, de la sala y del panel de amigos son ahora iconos.
- El registro de cambios se abre en las 10 versiones más recientes, y los botones de abajo pasan a las anteriores. En el panel de administración lo abre el número de versión de la esquina.
- La interfaz tiene relieve. Botones y paneles reciben luz desde arriba, las cartas, los esbirros y el mazo proyectan sombras suaves, una lámpara cálida cuelga sobre el tablero, y una carta bajo el cursor gira un poco y atrapa un brillo. En dispositivos poco potentes, «Efectos reducidos» en los ajustes lo apaga.
- El mazo está de canto en una ranura de la mesa y adelgaza al robar, y la carta robada sale de la ranura. Una carta barajada en un mazo vuela allí desde donde estaba, y las cartas destruidas en un mazo salen de él y arden. El rastreador de mazo muestra las cartas barajadas que conoces, con una sección para el mazo del rival.
- Una carta cambiada en tu mano crece un poco en vez de dejar un rastro verde, las cartas que se transforman cada turno brillan, y las piedras de hechizo muestran cuánto les falta para mejorar. Un esbirro que invoca varios esbirros los coloca a ambos lados. Los espectadores ven las dos manos donde están en la partida.

### Corregido
- La marca de Veneno vuelve a verse en los esbirros. «Terminar turno» gira una sola vez cuando el rival termina su turno, y las marcas de Secreto y de misión quedan encima de un héroe nuevo.
- La música ya no se calla tras una victoria o una derrota, en la sala o en los torneos. El interruptor Estándar/Salvaje del entrenamiento se queda en pantalla, los botones de la Arena en la partida por código ya no tapan la esquina de amigos, y los fragmentos de un héroe destrozado muestran el retrato como se veía en la mesa.

## [0.77.1] - 2026-12-01

### Corregido
- En el navegador, los juegos y los paquetes de medios vuelven a descargarse de un servidor. Antes la descarga terminaba pero el paquete no se instalaba: «Esto no es un paquete de juego» y «La descarga está dañada».
- Un servidor recién añadido se abre al momento: «Abrir» lleva a su inicio de sesión. Antes «Abrir» no hacía nada hasta salir de la lista de servidores y volver.
- En el panel de administración, las imágenes y sonidos de un juego aparecen bajo ese juego, con sangría. Si el servidor no tiene el juego, el paquete aparece aparte al final, con un aviso.
- El servidor rechaza imágenes y sonidos hasta tener su juego, y lo dice claramente. Un juego no se puede borrar mientras haya imágenes y sonidos para él en el servidor: el panel los nombra y hay que borrarlos primero.

## [0.77.0] - 2026-11-30

### Añadido
- El servidor tiene ahora una clasificación pública para cada versión del juego: el botón «Clasificación» en el menú de la versión o en la sala. La pestaña «Clasificatoria» muestra puestos, rangos y estrellas, números de Leyenda y una lista aparte «Top 100 Leyenda». La pestaña «Arena» muestra la media de victorias, la mejor partida, las partidas de 12 victorias y el número de partidas. Tu puesto aparece arriba, tu fila está resaltada y la lista avanza de 50 en 50.
- Ahora solo tú ves el nombre de tu cuenta. En amigos, chats, partidas, torneos, repeticiones y la clasificación, los demás jugadores ven tu etiqueta. El servidor te da una, y puedes cambiarla en el panel de amigos.
- Las imágenes, sonidos y música de un juego pueden venir ahora en paquetes de medios aparte. Clásico es el juego en sí (las reglas de cada versión, nuestros sonidos y música) y el paquete de medios «Clásico: imágenes y música» (el arte de las cartas, los fondos y tableros de cada expansión, la música libre). Ambos vienen con el juego.
- Un paquete de medios se instala desde un archivo o desde un servidor. Sus imágenes, sonidos y música se suman a la elección del juego en la biblioteca y en la lista de juegos de un servidor. Si lo borras, su aspecto desaparece. Sin paquetes de medios el juego dibuja las cartas por sí mismo. Un servidor recibe y reparte paquetes de medios como los juegos, y muestra cada uno bajo su juego.

### Cambiado
- Los juegos grandes (Clásico con todas sus versiones) ya no congelan el navegador: antes, al entrar por primera vez en Clásico, la página se detenía unos 37 segundos. Elegir versión, los mazos, las plantillas de un mazo nuevo y la primera comprobación de un mazo se abren ahora en una fracción de segundo en vez de 2–6 segundos.
- En ordenador y Android un juego instalado se descomprime una vez en segundo plano (el paso «Descomprimiendo» en la ventana de instalación, visible en cualquier pantalla) y después se lee desde su carpeta. El archivo del juego se queda. Los juegos instalados antes se descomprimen solos al primer inicio del nuevo cliente. Un servidor también descomprime cada juego una vez junto a su almacén; lo que se descarga sigue siendo el archivo del juego.
- «Informar de un problema» es ahora un icono junto al botón de Amigos. Está en cada pantalla (menús, partida, ver la partida de un amigo, repeticiones), y el botón de Amigos ya no lo tapa. El número de respuestas sin leer aparece en el propio icono.

## [0.76.0] - 2026-11-28

### Cambiado
- El juego tiene ahora dos juegos: Clásico (todas las versiones de 2014 a 2019 en un paquete) y Neon. Los paquetes sueltos (Clásico 2014, Naxxramas y las expansiones) desaparecen del juego y del servidor; sus partidas y mazos antiguos siguen en la base de datos del servidor.
- Clásico se abre en la pantalla «Versiones»: las versiones por época, cada una con su fecha y lo que cambió. «Jugar en esta versión» la abre como un juego propio, con su menú, modos, Arena, clasificación y mazos; dentro no se puede cambiar a otra versión: «Abandonar la partida» vuelve a la lista. «Comparar versiones» también está ahí, en local y en un servidor.
- Cada versión luce como su expansión: el menú, la colección, el tablero y las pantallas de victoria, derrota y empate. Cada imagen, sonido y fuente se guarda una sola vez en el paquete.
- Los mazos son de cada versión; tus mazos antiguos de Clásico (en el dispositivo y en el servidor) se copian una vez a la versión de mayo de 2014. Un torneo se crea en una versión y un modo. Un jugador puede tener hasta 1000 mazos en un servidor en vez de 100.

## [0.75.0] - 2026-11-26

### Añadido
- ClassicHS Studio, un editor de cartas: una aplicación aparte para ordenador y navegador. Empieza un juego propio o abre una copia de un paquete instalado: nombres en 8 idiomas, reglas, imágenes, música y sonidos del juego, clases con héroes y poderes de héroe, expansiones, rarezas, tipos y mazos listos. Un juego se comprueba con bots, se guarda como .cardpack, se instala en el juego, se sube a un servidor y se prueba en una partida contra el bot. Los cambios se guardan solos.
- Cartas en el Studio: un formulario con los valores, el tipo, la rareza, la clase (o varias), la expansión y las palabras clave, el nombre y el texto en 8 idiomas con resaltado, la imagen con encuadre, sus sonidos y frases; la carta y el esbirro en el tablero se ven al momento, como los dibuja el juego.
- Efectos hechos de bloques «cuándo, sobre quién, qué hacer»: Grito de batalla, Último aliento, Combo, Secretos, auras, inicio y fin del turno, ataque y daño, 19 acciones (daño, curación, robar, invocar, mejoras, Congelar, Transformar, Descubrir y más). El Studio escribe el script Lua y sugiere el texto de la carta; el script se puede editar a mano.

## [0.74.0] - 2026-11-26

### Añadido
- Subservidores: un servidor aloja muchos servidores de juego, cada uno en su dirección `/s/<nombre>` con sus jugadores, juegos, clasificaciones, torneos, chats, repeticiones y ajustes. Una sola cuenta sirve en todos los subservidores. Una invitación de administrador crea un subservidor nuevo; el superadministrador fija la cuota de subservidores y los límites (jugadores, paquetes, almacenamiento), el administrador de un subservidor solo puede bajarlos. La página «Servidores» del superadministrador: lista, suspensión, disponibilidad, entrar al panel de cualquier subservidor, borrado. Una biblioteca de juegos común para todos los subservidores más los juegos propios de cada uno.
- Roles y permisos en lugar de «administrador o no»: superadministrador, administrador, moderador, observador y roles propios hechos de permisos. Cada acción de administración comprueba su permiso, la página «Roles» los asigna, el registro muestra quién cambió qué y cuándo.
- Informes de problemas desde el juego: un botón con el número de respuestas sin leer, una captura (hasta 10 MB) y un mensaje de voz (hasta 1 minuto), enviados en el siguiente inicio de sesión sin conexión. «Mis informes» es el hilo con el administrador, abierto o cerrado. El panel tiene la lista con no leídos, el hilo con imágenes y voz, Resuelto, Rechazado, unir duplicados, borrar y purgar los antiguos, exportar uno o muchos en zip o JSON y «Copiar para un agente».
- Chats de torneo: un chat común en la lista de torneos y uno por torneo, marcas «admin» y «creador», un mensaje borrado por un moderador queda como «borrado por …», el chat de un torneo se cierra 10 minutos después de su final. El panel muestra los chats y escribe en ellos. Chats y mensajes privados se guardan 2 semanas; el superadministrador fija el plazo (o ilimitado).

### Cambiado
- La dirección de un servidor en el juego puede llevar ruta (`https://servidor/s/nombre`).
- El entrenamiento recuerda Estándar o Salvaje; las repeticiones guardan el formato; «Comparar versiones» ya no cuenta el marcado del texto como un cambio.
- El servidor cuenta la memoria de los conjuntos de reglas (448 MB) en vez de su número.

### Corregido
- Bendición de sabiduría roba una carta por bendición, no dos. Fuerza de la Naturaleza no se juega con el tablero lleno. Agonía de Escarcha trae de vuelta al esbirro de su último golpe. C'Thun devuelto por Redención o Resurrección recibe todas las mejoras de los cultistas.

## [0.73.0] - 2026-11-26

### Añadido
- Un juego nuevo, «Hearthstone 2014–2019: todas las versiones»: un paquete con las 58 versiones del juego, desde el lanzamiento en marzo de 2014 hasta julio de 2019. Cada versión tiene sus cartas, poderes de héroe y fichas, los textos de ese parche en 8 idiomas y sus reglas: Soltad a los perros por 2 en el lanzamiento, los debilitamientos de Leeroy Jenkins, el Comandante Grito de Guerra, Yogg-Saron e Innervar, el antiguo orden de daño de Flagelo, los líderes múrloc antes y después de 6.2, Marin el Zorro y SN1P-SN4P entregados antes de sus expansiones, y mucho más.
- La elección de versión en la biblioteca: versiones agrupadas por época, cada una con su fecha y lo que cambió. «Comparar versiones» muestra cada carta que difiere entre dos versiones cualesquiera: a la izquierda como en la primera, a la derecha como en la segunda, los cambios rodeados en rojo; después las cartas añadidas y retiradas, con filtros por clase, cambio y nombre.
- Estándar y Salvaje desde Susurros de los Dioses Antiguos: las expansiones de cada formato en su época, una partida Estándar crea solo cartas aleatorias Estándar, los mazos Salvajes están marcados, el editor de mazos filtra por formato. La Arena de cada versión ofrece las cartas y prohibiciones de su época. Cada versión tiene sus mazos de HearthPwn: 2370 en total.
- Partidas en el servidor: la pantalla «Jugar» elige la versión y el modo. Cada versión y cada modo tiene su clasificación y sus rivales.
- Las herramientas de depuración conocen todas las mecánicas: el editor de escenas admite cartas de héroe, cualquier poder de héroe, misiones, palabras clave y etiquetas con número, mejoras y el Último aliento de otra carta en cualquier carta. Cada carta tiene escenarios —genéricos y más de seiscientas interacciones difíciles de todas las expansiones— con marcas superado / fallado y un recorrido por todo el juego carta a carta; las marcas se exportan en JSON.
- La imagen de una carta puede moverse y ampliarse dentro de su ventana: art/<conjunto>/framing.json de un conjunto de imágenes, aplicado allí donde se ve la imagen.
- El modo clasificatorio de cada versión sigue las reglas de su época: estrellas por rango, bonificación por racha de victorias, rangos mínimos, reinicio de temporada (desde 2018: 4 rangos por debajo del mejor, nunca por debajo de 20 si llegaste a 15), los rangos de jugador nuevo 50–26 desde octubre de 2018; los nombres de rango como los tenía el juego. La Arena siempre llega a 12 victorias o 3 derrotas. La Arena de sus versiones recibe las 28 cartas de Tabernas del Tiempo y 9 cartas de BlizzCon, y desde el parche 14.2 Zayle, Capa Sombría, con sus cinco mazos.

### Cambiado
- Un juego de un servidor, de un archivo o del rival por código se instala en segundo plano y ya no se queda en el 99 %: comprobar un paquete de 60 MB lleva una fracción de segundo en vez de 7–19 segundos. Mientras tanto puedes salir de la pantalla o jugar una partida; un recuadro en cada pantalla muestra la etapa. Al subir tu propio juego a un servidor, y en el panel de administración, se ven las etapas del servidor.
- Móviles y plegables: cada pantalla se ve entera a cualquier tamaño y tras cada plegado, desplegado o giro; los menús ya no se desplazan como una página web.
- Mientras la mesa aún muestra el turno del rival, tu lado no delata nada: ninguna carta resaltada, el botón sigue en «Turno del rival»; todo se ilumina a la vez tras las animaciones.

### Corregido
- Historial de la partida: un esbirro Magnético que se fusiona tiene una línea propia («… se fusiona con …») en vez de la palabra «fuse».
- Texto de cartas sin maquetación escrita: una línea solo de palabras clave conserva su propia línea, como en el juego (Zilliax ya no pone «Magnético» en la misma línea que «Escudo divino»).
- Los juegos separados reciben las correcciones halladas al construir las versiones: el Cañón de barco dispara tras el Grito de batalla del pirata, la Sombra de la Nada ya no se destruye, Palabra de poder: Gloria cura a quien la lanza, el Retoño es una carta de druida, el Invocanieblas mejora también el mazo, Disparo certero ve a la Oveja de la Poción de polimorfia, y la Oscuridad ya no cuenta para los Gigantes de la jungla.

## [0.72.2] - 2026-11-20

### Cambiado
- Las versiones nuevas salen más rápido: la compilación en GitHub vuelve a usar su caché de bibliotecas de Rust, las pruebas del juego corren mientras se compilan las versiones de macOS y Windows, la etiqueta de versión ya no compila el juego por segunda vez y el servidor descarga su actualización directamente de GitHub.

## [0.72.1] - 2026-11-20

### Añadido
- Panel de administración, Juegos: se pueden marcar paquetes (uno a uno, una lista entera o todos) y borrarlos juntos. La confirmación enumera lo que se borra; un paquete que no se pudo borrar sigue marcado y el mensaje dice por qué.

### Corregido
- Supercolisionador: tras el golpe del héroe, el esbirro ataca a un vecino, con daño en ambos sentidos. Antes ese ataque nunca ocurría. Histeria colectiva ahora hace un ataque real también contra esbirros aliados, así que los efectos de ataque y los secretos se activan.

## [0.72.0] - 2026-11-19

### Añadido
- La Arena de Rastakhan 2018 (4 de diciembre de 2018): Arrasar por el daño excesivo en tu turno, un loa y un espíritu para cada clase, Zul'jin vuelve a lanzar cada hechizo jugado, la Sangre corrupta de Hakkar en ambos mazos; las cuatro nuevas cartas clásicas de noviembre de 2018.
- El Proyecto Armagebum 2018 (7 de agosto de 2018): esbirros con Magnetismo que se fusionan con Robots, cartas Omega para 10 cristales de maná, Proyectos para ambos jugadores, el Dr. Bum con un nuevo poder de héroe cada turno, los mazos de Mirífico, bombas en el mazo del rival.
- El Auge de las Sombras 2019 (9 de abril de 2019): los hechizos dobles vuelven una vez más a la mano, los Planes crecen cada turno en la mano, Lacayos con pequeños Gritos de batalla, los villanos de la Liga del MAL: Rafaam convierte tu mano y tu mazo en esbirros legendarios, Hagatha crea un Horror con dos hechizos, Lazul revela cartas de la mano del rival.
- La mesa muestra dónde cae un efecto. Cuando se mejoran cartas en la mano, una franja de luz pasa por la mano y suben flechas sobre las cartas. Un efecto sobre un mazo lo hace crecer y brilla un anillo encima. Un poder de héroe nuevo o más barato se ilumina en su sitio.
- Una carta barajada en un mazo (el tuyo o el del oponente) vuela a ese mazo desde lo que la envió: el hechizo jugado, un esbirro, un héroe, una mano o el otro mazo. Una carta añadida a una mano también vuela desde su origen: Pillaje toma cartas del héroe rival, una carta creada por un esbirro sale del esbirro. Una carta que no puedes ver vuela boca abajo.
- Justa: sale una carta de cada mazo, cada una con el nombre de su dueño y su coste en grande al lado. La carta ganadora se ilumina, la perdedora se oscurece y luego ambas vuelven a sus mazos.
- Los efectos de inicio de partida se ven en la mesa. La carta de Baku la Devoralunas o de Genn Cringrís vuela al poder de héroe, que se ilumina, nuevo o más barato. Cinco esbirros legendarios vuelan de la carta del Príncipe Malchezaar al mazo, y el historial tiene una línea para él.
- Un hechizo con objetivo, mientras apuntas, se convierte en un remolino de luz de su elemento al inicio de la flecha. Si lo devuelves a la mano, vuelve a ser una carta. El oponente sigue viendo solo la flecha desde el dorso de la carta.
- Un secreto que se activa aparece en grande justo encima de su sitio: su dorso crece y se da la vuelta como carta, con el sonido de revelación propio del secreto.
- El botón Fin de turno se da la vuelta cuando el turno pasa al oponente y al revés.
- El historial tiene líneas para mejoras de cartas ocultas: «3 cartas del mazo del oponente obtienen +1/+1».
- Con el teléfono en vertical, el juego pide girarlo. En horizontal, todas las pantallas salvo la partida ocupan todo el ancho con el texto más grande, y lo que no cabe en altura se desplaza con el dedo.

### Cambiado
- Los iconos de ataque, salud, armadura y durabilidad están en las esquinas de la carta y sobresalen un poco del borde, y la espada del ataque apunta hacia fuera. El texto gana alrededor de una quinta parte de espacio. Los textos de las cartas se ajustan de nuevo: más grandes donde caben, cortados por palabras y con las líneas más juntas cuando no hay otra forma. Ningún texto de ningún juego se sale ya de su marco ni queda bajo los iconos, ni en la mano, ni al cambiar cartas, ni en la carta grande. La gema de rareza ya no tapa el nombre, y el número de copias en el editor de mazos va sobre una placa oscura.
- La carta grande muestra solo sus propias cartas relacionadas: en un objeto sin identificar, sus cuatro versiones. Si son más de seis, giran despacio como una rueda vista de lado. Las cartas de tres clases llevan una marca con sus clases arriba a la derecha en lugar de una línea bajo la carta. La copia de Eco aparece envuelta en llama gris en lugar de oscurecida, y su texto se lee como el de cualquier carta. Un poder de héroe pasivo, como el de Hagatha, ya no muestra coste.
- Los números de las cartas en la mano se colorean como en el tablero: Ataque y Salud por encima de los impresos en verde, por debajo en rojo, y destellan al cambiar. El coste de un poder de héroe es verde cuando baja y rojo cuando sube. El Ataque de un arma por debajo del impreso ahora es rojo.
- El daño y la congelación llegan en el mismo momento: Descarga de Escarcha, Cono de frío, Ventisca y el golpe de un Elemental de agua golpean y congelan a la vez.
- Nueva congelación: cristales de hielo crecen sobre el retrato desde el borde, hay escarcha en el contorno y brillos recorren el hielo. Cuando un esbirro o un héroe se descongela, el hielo se derrite.
- El entrenamiento va en tres pasos: el mazo, el rival y luego la dificultad del bot en una lista de la más fácil a la más difícil, cada nivel con un dibujo de su fuerza. Un mazo nuevo empieza eligiendo al héroe por su retrato, en una cuadrícula de tres por tres. La ventana de la partida de torneo se pliega en un botón arriba de la pantalla y vuelve a abrirse desde él. Ya no tapa la partida, ni el mulligan ni el resultado.
- El Lechúcico de la selva vuelve a ser una Bestia en los juegos de La Liga de Expedicionarios a El Bosque Embrujado, como en Hearthstone hasta el parche 11.4 (2018). No tenía tipo, y las cartas que buscan Bestias no lo contaban.

### Corregido
- Una partida en el servidor (clasificatoria, casual, Arena, contra un bot) ya no se congela tras una elección que no cambia nada a la vista. Pasaba con la Adaptación del Polluelo sañoso tras su ataque: al elegir Provocar, Viento furioso o Escudo divino, el jugador no podía hacer nada hasta que el temporizador terminaba el turno.
- En la pantalla «Juegos», el panel derecho con la descripción del juego se desplaza, y los botones «Jugar a este juego» y «Borrar» quedan debajo, siempre a la vista. Con una descripción larga se salían por el borde inferior de la ventana, también en el móvil.
- La música de un esbirro legendario al jugarlo sigue ahora el volumen de los efectos de sonido y no el de la música. Con la música baja apenas se oía bajo los sonidos de la carta, y con la música apagada no sonaba.
- La música de un esbirro legendario vuelve a sonar al jugarlo en un juego con sus propios sonidos originales. Mientras no se elegía a mano un conjunto de sonidos, sonaba el generado: se oían las frases de las cartas, pero no la música de los legendarios ni los sonidos propios de las cartas. Ahora suena el conjunto de sonidos original del juego mientras no elijas otro.
- Las pantallas fuera de la partida están más ordenadas. En la biblioteca de juegos cada juego tiene su propio mosaico con imagen y nombre, y debajo el nombre completo con el año y el tamaño del archivo en el idioma de la interfaz; un error al añadir un archivo se ve entero. Los avisos ocupan varias líneas, se cierran con una cruz y se muestran también sin iniciar sesión en un servidor. El panel de amigos, el chat y las ventanas del servidor ya no dejan ver la pantalla de detrás, y una etiqueta guardada aparece en el panel al momento. Los errores de inicio de sesión, los resultados de la comprobación de un paquete y una dirección de servidor incorrecta se explican en el idioma de la interfaz. En las repeticiones los nombres largos terminan en puntos suspensivos, y «Ver» está desactivado para un juego que no está en el dispositivo, con una pista que dice qué falta.
- Los títulos de los juegos usan ahora Alegreya SC. En la fuente anterior el 1 parecía una I y «OO» se fundía en anillos; la nueva tiene cirílico, así que los títulos rusos se ven como los ingleses.
- En el navegador, el juego ya no ocupa cada vez más memoria con cada partida. Cada pista de música reproducida se quedaba para siempre en la memoria de la página, unos 30 MB por partida, y tras unas horas de torneo el navegador se volvía lento. Además, la lista de torneos ya no vuelve a dibujar cada fila en cada fotograma, y la página de un torneo, mientras juegan bots en él, se actualiza como mucho una vez por segundo.
- Los nombres largos ya no se cortan ni se meten en el texto de al lado. El nombre del héroe en la lista de mazos, el del rival en la Arena y el nombre del juego en la cabecera del lobby se desplazan despacio de un lado a otro, la descripción de un mazo ya hecho se parte en líneas y el código del mazo en la ventana de exportar se ve entero. Las ventanas de los mazos tienen su propio fondo, y un error al importar se queda en su ventana. Las cartas ofrecidas en la Arena ya no tapan la línea de reglas, el resultado de la última partida clasificatoria ya no se queda en las pantallas de la Arena, el interruptor «Pantalla completa» se ve bien también apagado, la pista del tutorial se lee también sobre el tablero claro y el nombre del juego en la página de un torneo está traducido.
- La mesa de juego está más ordenada. La misión y los secretos se colocan en semicírculo sobre el retrato del héroe, y el contador de la misión ya no queda sobre el marco. El contador de maná tiene su propio fondo delante de la mano, así que la última carta ya no tapa sus cifras. «¿Rendirse?» se abre en una ventana propia, la mesa ya no se ve a través de la imagen del resultado, el botón «Turno rival» no se sale de la ventana y la cuenta atrás del cambio de cartas es más grande. Un segundo clic derecho o toque cierra los emotes. Una carta con más de seis consejos los hace girar despacio, de abajo arriba. Los nombres largos en la ventana de un turno del historial pasan a una segunda línea.
- Espectador y repeticiones. El reloj de la partida muestra al espectador el tiempo desde el inicio, no 0:00. En lugar de la franja «Espectador» hay un ojo bajo el botón de amigos: púlsalo para ver quién juega contra quién. Un chat plegado durante la partida es estrecho y queda junto al nombre del jugador, sin tapar la mano. En el visor de repeticiones la barra inferior muestra el turno, los nombres y el resultado, y el nombre del jugador junto a la mesa se parte por palabras. Un nombre nuevo en el servidor o en el perfil tiene ahora 16 caracteres como máximo; los nombres antiguos más largos se muestran con «…».

## [0.71.1] - 2026-11-13

### Corregido
- La partida ya no se congela medio minuto en los juegos grandes, como El Bosque Embrujado, la primera vez que una carta inflige daño o cura (pasaba con el Bibliotecario kóbold al dañar a su propio héroe) o cuando hay que dibujar una carta sin imagen. El juego planeaba entonces las imágenes dibujadas de todas las cartas a la vez; ahora tarda un instante.

## [0.71.0] - 2026-11-12

### Añadido
- Un contador de fotogramas por segundo: el interruptor «Contador de FPS» de los ajustes (desactivado por defecto) los muestra en pequeño en la esquina superior izquierda de cada pantalla.
- Sonido Opus: todos los sonidos, frases y música de los paquetes son ahora Opus, y el juego los reproduce en todas las plataformas, también en el navegador. Más calidad: voz 48 kbps, sonidos 96 kbps, música 128 kbps.
- Los paquetes pueden dar a las cartas sonidos por función: apuntar (suena mientras se elige un objetivo), proyectil, impacto, activación, revelación de un secreto, progreso de una misión, rotura de un arma; música para la mano inicial, la victoria y la derrota. Una carta sin sonido propio usa el común.

### Corregido
- La música del menú vuelve a estar en el juego compilado: faltaba en las versiones.
- El poder de héroe, la revelación de un secreto, el progreso de una misión y el inicio del turno vuelven a sonar en la partida; el sonido «tu turno» solo suena en tu turno.

## [0.70.0] - 2026-11-12

### Añadido
- **Once juegos nuevos, las expansiones después de Naxxramas.** Cada uno tiene todas las cartas de los juegos anteriores (Básicas, Clásicas, Naxxramas y los siguientes en orden), y cada carta es como era el día del lanzamiento de la expansión: coste, estadísticas, raza, textos en 8 idiomas. Cada juego tiene sus plantillas de mazos del meta de la época (de 10 a 19), bots que lo juegan, su propio aspecto y un símbolo de expansión.
- Goblins y Gnomos 2014 (cartas al 8 de diciembre de 2014): mecas, piezas de repuesto, Megaviento furioso, Cabeza de Mimiron.
- La Montaña Roca Negra 2015 (2 de abril de 2015): dragones y cartas «si tienes un dragón en la mano», Emperador Thaurissan, Nefarian.
- El Gran Torneo 2015 (24 de agosto de 2015): Inspirar, Justas, poderes de héroe mejorados.
- La Liga de Expedicionarios 2015 (12 de noviembre de 2015): Descubrir, Reno Jackson, Brann Barbabronce.
- Susurros de los Dioses Antiguos 2016 (26 de abril de 2016): C'Thun y sus rituales, N'Zoth, Yogg-Saron y los doce cambios de cartas Clásicas de ese día.
- Una noche en Karazhan 2016 (11 de agosto de 2016, la primera ala): los portales, Medivh, el Guardián y Atiesh, Príncipe Malchezaar, Barnes.
- Mafias de Gadgetzan 2016 (1 de diciembre de 2016): gólems de jade, Kazakus, cartas de tres clases a la vez.
- Viaje a Un'Goro 2017 (6 de abril de 2017): misiones y sus recompensas, Adaptación, elementales, esbirros latentes.
- Caballeros del Trono Helado 2017 (10 de agosto de 2017): las cartas de héroe de los caballeros de la Muerte, Robo de vida, una zombestia hecha de dos bestias.
- Kóbolds & Catacumbas 2017 (7 de diciembre de 2017): esbirros directamente del mazo al tablero, piedras de hechizo que crecen, armas legendarias.
- El Bosque Embrujado 2018 (12 de abril de 2018): Eco, Embestir, cartas para mazos solo de coste par o solo de coste impar (Genn y Baku).
- Los juegos nuevos no están en las versiones del cliente, así que las aplicaciones de escritorio, Android y navegador no han crecido. Descarga un juego desde un servidor o instala el archivo ClassicHS-x.y.z-<juego>.cardpack de la página de la versión. Cada juego es independiente y no necesita ningún otro: lleva las imágenes de las cartas antiguas, y las cartas nuevas tienen imágenes dibujadas sencillas.
- Las cartas en la mano cuya condición se cumple ahora brillan en amarillo: Combo, «si tu mazo no tiene cartas repetidas», «si tienes un dragón en la mano» y más.
- Las cartas de las expansiones muestran su símbolo de expansión, también junto a la carta grande; la colección tiene un filtro por expansión.
- El tablero y el historial de la partida muestran las mecánicas nuevas: una Justa con una carta de cada mazo, el progreso de una misión junto a su héroe, esbirros latentes, un turno extra, cartas de héroe con su armadura, Robo de vida, cartas de varias clases.
- En tu propio paquete local con sonidos, las cartas legendarias tienen su música: suena cuando se juega la carta, y la música de fondo baja mientras tanto.

### Cambiado
- La mecha del turno arde hacia el botón Terminar turno, como en Hearthstone.
- Cada lado tiene como máximo 5 Secretos, como en Hearthstone desde 2014. Un sexto Secreto no se puede jugar desde la mano, el Científico loco con cinco deja su Secreto en el mazo, y la Mística de Kezan destruye un Secreto en vez de robarlo.
- Un paquete puede pesar hasta 1 GiB (2 GiB descomprimido), en el cliente y en un servidor, también el paquete de un jugador. El servidor lee un paquete del disco por partes y nunca lo guarda entero en memoria.
- El servidor instala sus juegos incluidos en segundo plano: tras una actualización acepta jugadores al momento, y un juego nuevo aparece en la lista en cuanto pasa su comprobación.

### Corregido
- Un bot que no puede hacer su jugada (por ejemplo, tras un error en el script de una carta) ya no la repite sin fin: se detiene con un solo error.
- El texto alemán del poder de héroe mejorado del Paladín en Clásico ya no muestra corchetes vacíos.

## [0.67.0] - 2026-11-11

### Añadido
- Bots en los torneos: el creador añade bots de un nivel elegido (Fácil, Medio, Difícil, Muy difícil — dos de cada uno en el servidor) hasta el límite de jugadores y puede quitarlos. Los bots traen mazos del juego, aceptan sus enfrentamientos, vetan, eligen mazo y juegan cada partida hasta el final; sus enfrentamientos van a la vez. El creador siempre puede ver los enfrentamientos del torneo; las repeticiones se guardan. Un bot ocupado en otro torneo solo queda libre cuando este acaba.

## [0.66.0] - 2026-11-10

### Añadido
- Panel de administración, página de un jugador: por juego — el rango (rango, estrellas, Leyenda, racha, MMR ocultos; volver al inicio de temporada), los ajustes del juego, los mazos (sus cartas, copiar el código, añadir desde un código comprobado con las reglas, renombrar, borrar, copiar a otro jugador); la racha de Arena (victorias, derrotas, reinicio, fin); la etiqueta. Los cambios llegan al momento al jugador si está conectado y van al registro. El código de un mazo (formato de Hearthstone) se puede copiar donde el panel muestre mazos: estadísticas, la página de una partida, los participantes de un torneo.

## [0.65.0] - 2026-11-10

### Añadido
- Muy difícil en el servidor: los bots del admin pueden jugar a ese nivel, y una Leyenda en clasificatoria que espera mucho a un rival recibe un bot automático Muy difícil en vez de Difícil (3 segundos por decisión en el servidor).

## [0.64.0] - 2026-11-10

### Cambiado
- El bot Muy difícil del entrenamiento es más fuerte: busca un plan para todo el turno (búsqueda en haz), mira la respuesta del rival y su propio turno siguiente, y juzga las posiciones con un modelo aprendido de 2000 partidas. Gana el 60 % de las partidas contra Difícil (400 partidas con 19 mazos) y el 72 % contra Medio. Como antes, piensa hasta 6 segundos por decisión y termina 10 segundos antes del final de su turno.

## [0.63.0] - 2026-11-10

### Añadido
- Panel de administración, estadísticas: una matriz clase contra clase (tasa de victorias de la fila contra la columna, partidas, de rojo a verde, espejos en la diagonal, total de cada clase); periodos anteriores a elegir — ayer, cualquier día pasado, semana, mes, año. Las estadísticas diarias de mazos y cartas se guardan 400 días; las estadísticas ocupan casi la mitad que antes.

## [0.62.0] - 2026-11-10

### Añadido
- Panel de administración: la versión del servidor en la esquina de cada página; el panel principal muestra cuánto ocupan la base de datos y el almacén de paquetes.
- Panel de administración: la repetición de cualquier partida en su propia página — Play la abre abajo como en el cliente (una versión web reducida solo con el visor de repeticiones; toma el paquete del juego del servidor). Se cierra con su aspa o al cambiar de página.
- Panel de administración: estadísticas al estilo de HSReplay por juego — tasa de victorias de las clases por modo y rango, los 20 mejores mazos y los 5 mejores de cada clase, las cartas (en cuántos mazos, copias, tasa de victorias de los mazos, cuánto se juegan y la tasa al jugarlas, el mulligan: conservada o cambiada), para esta hora, día, semana, mes, año y desde siempre, con gráficos y los nombres de las cartas en inglés. Se actualizan tras cada partida; las partidas anteriores salen de sus repeticiones.

## [0.61.0] - 2026-11-10

### Añadido
- Los bots del servidor juegan a todos los juegos del servidor, no solo a Clásico: cualquier juego incluido o subido. Si no se encuentra rival en el tiempo fijado en el panel de administración, llega un bot con un mazo de las plantillas de ese juego (o el mazo inicial de una clase) y juega con sus cartas.
- Vuelve al entrenamiento el bot Muy difícil — el primer bot difícil: sopesa cada acción en hasta 200 suposiciones de las cartas ocultas y todo el turno del rival. Piensa mientras le quedan más de 10 segundos de turno, luego toma lo mejor que encontró y termina el turno rápido: nunca se bloquea ni se salta un turno.

## [0.60.0] - 2026-11-10

### Añadido
- **Un juego nuevo, Naxxramas 2014**: todas las cartas Básicas y Clásicas y las 30 cartas de La maldición de Naxxramas con sus fichas, cada una como en el lanzamiento de la aventura (22 de julio de 2014): Enterrador +1/+1, Eructalodos 3/5, Reencarnación a 2, sin raza No muerto, el Arco de cuerno de águila crece solo con tus Secretos (parche 1.1.0.6024).
- Nuevas mecánicas en el motor: Estertores dobles (Barón Osahendido), Veneno (Maexxna), los esbirros muertos este turno vuelven (Kel'Thuzad), los hechizos rivales cuestan más (Loatheb), Feugen y Stalagg, Científico loco, Semillas venenosas, Reencarnación y más.
- 10 plantillas de mazos del meta de 2014, bots que juegan a Naxxramas, su propio aspecto (menú, tablero, pantallas de resultado) e ilustraciones 2D simplificadas para las cartas nuevas; se instala como un paquete normal y está en el servidor.

## [0.51.0] - 2026-11-10

### Cambiado
- Las cartas Clásicas y Básicas son como en junio de 2014 (el último parche antes de Naxxramas), según los datos del juego de entonces y el historial de la Hearthstone Wiki: Cabecilla de los Defias 2/2; Perdición inflige 2 y invoca a uno de los seis demonios de 2014; el Arco de cuerno de águila crece con cualquier Secreto revelado; la Hermana risueña cuesta 3; vuelve la Súcubo (no el Acechador vil); la Sombra de nada desaparece al final del turno; los Mecas y No muertos de 2014 no tienen raza; 37 textos y más de 40 nombres como en 2014 en todos los idiomas.
- Nozdormu funciona: mientras está en el tablero, un turno dura 15 segundos — en un servidor, en el entrenamiento contra el bot y en la partida por código (con la mecha).

### Añadido
- Las voces originales de cartas y héroes en tu paquete local: el sonido y la frase de un esbirro al llegar, atacar y morir, los sonidos de los hechizos, los emotes y frases de los héroes (no hay maná suficiente, no puede atacar, inicio). El paquete se construye localmente (tools/fetch_original_sounds.py, pack.py --sound-set y --voice) y no se envía a ninguna parte.
- En tu paquete local de ilustraciones: las ilustraciones de 2014 de las cartas que cambiaron después (Súcubo, Arpía Furia del Viento, Guardiana de secretos, Eviscerar, Mordisco, Disparo mortal, Rompecráneos).

### Corregido
- Los efectos durante un ataque ocurren a mitad de camino: el ataque se detiene, el Secreto se revela y actúa por completo (Sacrificio noble — el ataque va al Defensor, Redirección — al nuevo objetivo, Trampa congelante — el atacante vuelve a la mano, Vaporizar — el atacante muere en el camino, Trampa explosiva), y la curación de la Campeona de veraplata también a mitad de camino.
- El Escudo divino se rompe en el mismo momento en que el atacante recibe su daño.
- La durabilidad de un arma por debajo de la de su carta es roja, como la salud herida.
- El daño con hechizos en un esbirro tiene un nuevo efecto mágico; un esbirro dormido suelta z verdes; los efectos ocultos (Corrupción y otros) se marcan en el esbirro y se describen en su carta grande.
- Las cartas descartadas salen volando hacia arriba y arden; una carta copiada de la mano del rival sale de esa mano.
- El paquete de un jugador en un servidor puede pesar hasta 128 MiB (como en el cliente).

## [0.50.0] - 2026-11-09

### Añadido
- **Torneos** en un servidor: cualquiera crea uno desde «Torneos» en el menú del juego. Formatos: eliminación (una o dos vidas, con cuadro de perdedores), sistema suizo, todos contra todos, equipos (Scheveningen). Series Conquest o Last Hero Standing, de Bo1 a Bo7, con o sin vetos. Inscripción, mazos de clases distintas, el cuadro, puestos con medallas para los 3 primeros, pestañas Próximos, Terminados, Cerrados. Un minuto para cada paso de un enfrentamiento (aceptar la partida, vetar, elegir mazo).
- **Repeticiones**: cada partida del servidor se guarda; las 10 últimas están en «Repeticiones» del menú del juego. Se ven avanzando por turno y por acción, con las dos manos a la vista. Exportar e importar un archivo de repetición.
- **Ver** la partida de un amigo: «Ver» en la lista de amigos. En los torneos, el creador y los jugadores eliminados pueden ver los enfrentamientos con las manos a la vista, si el creador lo permite.
- **Registro con clave de invitación**: el admin lo activa en el panel de administración, crea claves (una nota, cuántos usos) y ve quién llegó con cada clave.
- En el panel de administración: la espera hasta que un bot sustituye a un rival real (de 0 a 10 minutos), las páginas de claves de invitación y de torneos, la descarga de la repetición de una partida.
- Paralaje en el menú principal: la imagen, las partículas y el polvo siguen al ratón o a la inclinación del teléfono.

## [0.42.2] - 2026-11-05

### Cambiado
- Pantalla táctil: ya no se puede sacar una carta directamente de la mano pequeña. El primer toque solo abre la mano (como en 0.42.0).

## [0.42.1] - 2026-11-05

### Corregido
- La búsqueda de partida en un servidor con un mazo guardado en el servidor no terminaba nunca: el servidor rechazaba el mazo por un campo de notas. Ahora el cliente no lo envía, el servidor acepta esos mazos y un rechazo detiene la búsqueda.
- Las partidas en un servidor (Arena, clasificatoria, normal) se congelaban cuando un esbirro llegaba al tablero: los números de la respuesta del servidor no coincidían con los de la mesa.
- Un mazo lleno ya no tapa el temporizador de la partida: la pila crece hacia abajo.
- Un esbirro soltado en el tablero durante una animación se coloca enseguida en su hueco y espera allí, en vez de volver a la mano.
- Pantalla táctil: puedes sacar una carta de la mano pequeña enseguida, sin tocarla antes para abrirla.

## [0.42.0] - 2026-11-03

### Añadido
- Pantalla táctil (Android y navegadores): la mano espera pequeña abajo a la derecha; un toque la abre y un toque fuera la cierra.
- Pantalla táctil: tocar una carta de la mano solo la muestra. Una carta se juega solo si la arrastras por encima del tercio inferior de la pantalla; si la sueltas más abajo, vuelve a la mano.
- Pantalla táctil: todas las listas (mazos, colección, juegos, servidor, amigos, chat, historial y más) se desplazan con el dedo, también si el gesto empieza en un botón; un gesto rápido sigue por inercia.
- Pantalla táctil: una pulsación larga muestra la descripción (las cartas de un mazo, el tuyo y el del rival; por qué un mazo no se puede jugar; qué hacen los botones) y funciona como clic derecho (las emociones de tu héroe).
- Pantalla táctil: en la colección y en el draft de la Arena un toque añade la carta; una pulsación larga solo la muestra.

### Cambiado
- El mazo de la mesa es claramente más grueso con muchas cartas y más fino con pocas.

### Corregido
- Un esbirro que colocas se queda en el hueco elegido mientras actúa su Grito de batalla, y no se mueve después (antes volvía un momento a la mano y regresaba volando).

## [0.41.1] - 2026-11-03

### Corregido
- «Subir un juego» a un servidor ahora también ofrece tu propia versión de un juego que el servidor ya tiene (las mismas reglas, tus propias imágenes): por ejemplo, Classic con tu propio conjunto de arte.

## [0.41.0] - 2026-11-03

### Añadido
- Un tutorial para Neonfall: seis misiones con sus jefes, desde la primera carta hasta todas las mecánicas del juego, en ocho idiomas.
- Añadir un juego desde un archivo muestra lo que pasa: la lectura del archivo con una barra de progreso y luego la comprobación.

### Corregido
- Las letras rusas no se veían en el paquete Classic: su fuente de títulos no tiene cirílico. Las letras que faltan salen ahora de la fuente del cliente y el título del menú del juego se escribe en mayúsculas.
- Un esbirro con Grito de batalla primero se coloca en el tablero (los demás le hacen sitio), luego actúa su Grito de batalla y luego queda en su sitio.
- Una carta robada por otra carta (Ingeniera novata) llega desde el mazo, no desde el esbirro.
- El juego de imágenes propio de un paquete importado (hecho con la carpeta de su autor) ya se puede elegir.

## [0.40.0] - 2026-11-03

### Cambiado
- El juego se llama **Classic Heroes Showdown** (abreviado Classic HS). Ahora es un motor de juegos de cartas: cada juego es un paquete con sus reglas, cartas, aspecto, música, tutorial y plantillas de mazos.
- Un menú nuevo: Jugar, Ajustes, Salir. Jugar → Directo (la biblioteca de juegos, luego el menú del juego elegido con su aspecto) o Servidor (conexiones, inicio de sesión, la portada del servidor con amigos y los juegos del servidor).
- Ajustes generales: idioma, volumen, dorso de carta, velocidad de animación, temblor, pantalla completa. Los juegos de imágenes y de música se eligen por juego (guardados en el servidor en modo servidor); las herramientas de depuración están en los ajustes dentro de un juego.
- Los mazos se guardan por juego; en un servidor son los mazos del servidor de ese juego y se pueden copiar allí los locales. Ya no hay mazos ya hechos en la lista: un mazo nuevo empieza desde cero o desde una plantilla del paquete.
- El tutorial y los efectos de escena (lluvia, nieve, brasas) ahora forman parte del paquete. El aspecto de taberna pasó al paquete Classic; el cliente en sí tiene un aspecto neutro.

### Añadido
- Herramientas de paquete en la biblioteca: construir un juego desde una carpeta, revisarlo (archivos, JSON, scripts Lua con número de línea, imágenes, traducciones, tutorial), jugar partidas de prueba entre bots e instalarlo.
- El sitio tiene una sección «Para desarrolladores»: crear tu propio juego, scripts de cartas en Lua, referencia de la API del motor, revisión y pruebas, un mapa interactivo de la arquitectura. La portada tiene el estilo de Neonfall.
- Al actualizar, los ajustes se trasladan solos: juegos de imágenes y música a Classic, servidores a conexiones, tus mazos a su juego.

## [0.32.0] - 2026-11-02

### Añadido
- Los mazos pueden guardarse en el servidor de juego: la marca de nube en un mazo. El mazo se guarda en cada cambio y aparece en tus otros dispositivos al iniciar sesión.
- Un nuevo juego de imágenes «2D simple» para Neonfall.
- Teléfonos: una pulsación larga en un campo de texto abre un menú (Pegar, Seleccionar todo, Copiar, Cortar); la contraseña de inicio de sesión tiene un botón Pegar.

### Corregido
- Las jugadas se muestran en orden y paso a paso: la carta del rival sale de su mano, una flecha muestra su objetivo y cada efecto se muestra por separado (Proyectiles arcanos y Bombardero loco golpean uno a uno). Funciona en ambos sentidos y también con animación rápida.
- Mulligan: las cartas cambiadas vuelven al mazo, las nuevas ocupan sus lugares, luego aparece la Moneda y las cartas pasan a la mano en el mismo orden.
- Android: no se podía pegar una contraseña copiada en el campo de inicio de sesión.
- Mientras se busca una partida en el servidor solo funciona Cancelar: otros modos, la Arena, cerrar sesión y cambiar de juego esperan a que se cancele la búsqueda.
- La versión web ya no carga una versión antigua desde la caché: una versión nueva se toma con una recarga normal.

## [0.31.0] - 2026-10-30

### Añadido
- Entrenamiento contra un bot inteligente del nivel que elijas: fácil, medio o difícil. Es el mismo bot que en el servidor; solo ve sus propias cartas. Funciona en todas las plataformas y sin conexión; el bot piensa en segundo plano y el juego no se congela.
- Servidor: si un jugador espera solo 30 segundos en la cola clasificatoria, casual o de arena, llega un autobot para una partida. Su fuerza depende del índice oculto del jugador; en la arena, de las victorias de la partida.
- Los bots de arena eligen un héroe al azar entre los tres; el bot fácil elige cartas al azar, el medio casi siempre las mejores, el difícil siempre las mejores según su curva de maná.
- Al pasar el cursor sobre una carta se ven las cartas que crea o invoca (fichas, transformaciones, cartas de Elige una, el poder de héroe).
- El editor de mazos muestra la curva de maná encima de la lista de cartas.

### Corregido
- Los bots del servidor ya no se quedan parados minutos con el tablero lleno ni pierden por movimientos tardíos. Un movimiento que llega después del final del turno se rechaza sin penalización, lo que también protege a los jugadores con conexión lenta.
- El motor de reglas es más rápido: copiar una partida unas 10 veces, un movimiento 3,5 veces.

## [0.30.0] - 2026-10-26

### Añadido
- El juego por códigos (directo, sin servidor) ahora funciona no solo en el navegador, sino también en Windows, macOS, Linux y Android. También entre plataformas distintas, por ejemplo navegador contra Android.

### Corregido
- Firefox: Ctrl+V y Cmd+V no pegaban texto en los campos, y un clic en un campo abría un menú «Pegar». Ahora pegar funciona y el menú ya no aparece.

## [0.29.2] - 2026-10-25

### Corregido
- Android: la aplicación no podía conectar con un servidor de juego — iniciar sesión, registrarse, jugar en línea, descargar juegos. Faltaba el permiso de acceso a Internet; ahora está y la compilación lo comprueba.

## [0.29.1] - 2026-10-24

### Añadido
- Administración del servidor: su propio icono de pestaña, la ficha dorada con el rombo oscuro del logotipo.

## [0.29.0] - 2026-10-24

### Añadido
- Bots en el servidor: el servidor pone a jugar a sus propios jugadores de Classic — en clasificatoria, partidas normales y Arena — para que siempre haya con quién jugar. La administración del servidor tiene una nueva página «Bots»: cuántos, su nivel (fácil, medio, fuerte), modos, horario y pausas; iniciar y detener en vivo; qué hace cada uno, su partida vista por él, su última decisión y su registro.
- Los bots juegan limpio: como cualquier jugador, por el mismo protocolo, y solo ven su lado; estiman las cartas ocultas del rival por probabilidades.

## [0.28.4] - 2026-10-24

### Añadido
- Un nuevo conjunto de imágenes para Classic, «Fotorrealista»: las 534 cartas en estilo fotorrealista con muy pocos detalles. Elígelo en Juegos → Classic 2014 → Imágenes de cartas (o en los ajustes).

### Corregido
- Android: el juego ya no se queda colgado en la pantalla de inicio. La compilación comprimía los juegos integrados (paquetes) dentro del APK y Android tardaba minutos en leerlos; ahora se guardan sin comprimir y el juego se abre en pocos segundos.
- Navegador: Ctrl+V (Cmd+V) en un campo de texto pega lo que hay ahora en el portapapeles. Antes, el primer pegado daba el contenido anterior (o nada), por ejemplo con una contraseña copiada de un gestor de contraseñas.
- Android: el campo de la contraseña está marcado como contraseña, así el teclado y el gestor de contraseñas pueden ofrecer la guardada; la dirección del servidor usa un teclado de direcciones.
- Teléfonos: el campo de texto sube por encima del teclado en pantalla; antes el teclado tapaba los campos de la parte baja y no se veía lo que se escribía. La ayuda de la lista de servidores ya no queda bajo el botón «Cerrar».

## [0.28.3] - 2026-10-24

### Corregido
- Android: la biblioteca de reglas del juego está compilada para páginas de memoria de 16 KB (teléfonos con Android 15 o posterior). Esos teléfonos abrían el juego en modo de compatibilidad o no lo abrían.
- Ya no hay servidor por defecto: el juego arranca y se juega sin servidor; añade uno más tarde en Ajustes → Servidores de juego (o con el botón del servidor en Partida en línea).

## [0.28.2] - 2026-10-23

### Añadido
- Un nuevo conjunto de imágenes para Classic, «Pintado simple»: las 534 cartas como ilustraciones pintadas con muy pocos detalles. Elígelo en Juegos → Classic 2014 → Imágenes de cartas (o en los ajustes).

## [0.28.1] - 2026-10-19

### Añadido
- Un nuevo conjunto de imágenes para Classic, «Dibujos 2D»: las 534 cartas en un estilo de dibujos animados plano. Elígelo en Juegos → Classic 2014 → Imágenes de cartas (o en los ajustes).

## [0.28.0] - 2026-10-16

### Añadido
- Un juego nuevo, Neonfall: ciberpunk en la inundada Vesper Arc. Tres campeones (Iris Null, Mother Rust, Director Vale), 60 cartas nuevas, su propio arte, sonidos, música, fuentes y un estilo neón. Es el juego por defecto del servidor.
- Una pantalla «Juegos»: elegir el juego, sus conjuntos de arte, sonidos y música, añadir tu propio juego desde un archivo .cardpack (también en el navegador), borrar los descargados.
- En el juego directo con códigos, un amigo puede enviarte un juego que te falta: consentimiento, transferencia con progreso, comprobación de integridad.
- Varios servidores de juego en los ajustes, cada uno con su sesión y sus amigos. Entrar en la misma cuenta en otro sitio cierra la sesión anterior («Iniciaste sesión en otro dispositivo»).
- El servidor reparte juegos: colas, rangos y Arena por juego; una partida amistosa en el juego propio de un amigo, descargado con consentimiento.
- Una comprobación de la firma de Android: python3 tools/android_keystore_check.py abre una página que comprueba los secretos de GitHub y crea una clave nueva.

### Cambiado
- El motor ya no sabe nada de Hearthstone: todo el juego —reglas, cartas, su lógica en un Lua pequeño, textos, arte, sonidos, rangos, temporizadores— está en un .cardpack. Classic 2014 pasó a ser un paquete así y se comprobó con 7833 partidas grabadas: los resultados coinciden bit a bit.
- El protocolo del juego directo es la versión 3: las versiones anteriores no pueden jugar con esta.

## [0.27.1] - 2026-10-15

### Corregido
- Las versiones de Windows y Linux vuelven a arrancar: el módulo de reglas ahora va junto al juego. Windows es un .zip (ClassicHS.exe con el .dll al lado); el AppImage lo lleva dentro. Las imágenes de la documentación ya no acaban en el juego.

## [0.27.0] - 2026-10-15

### Añadido
- Servidor de juego: un nuevo vestíbulo al estilo del juego — cajas de mazos con los héroes, un selector Normal/Clasificatoria, la medalla de rango con estrellas, un gran botón Jugar; la Arena con la entrada, grandes retratos de héroes, el draft y la pantalla de la racha hasta 12 victorias.
- El inicio de sesión en el servidor se recuerda: el juego entra solo al arrancar. Mientras estás conectado, cada pantalla tiene un botón de amigos: quién está en línea, buscando o jugando, solicitudes, ventanas de chat sobre el juego e invitaciones que puedes aceptar desde cualquier lugar.
- Un nuevo panel de administración del servidor: un panel en vivo, un registro de eventos con filtros (inicios de sesión, mensajes, jugadas, errores), partidas con sus jugadas en tiempo real, cuentas, conversaciones; temas oscuro y claro.

### Cambiado
- Todas las reglas del juego viven ahora en un solo módulo en Rust: funciona dentro del juego en todas las plataformas (como WebAssembly en el navegador) y en el servidor; la ventana del juego solo dibuja. Las reglas se comprobaron con 7833 partidas grabadas: los resultados coinciden con el motor anterior bit a bit.
- Partidas por el servidor: el servidor lleva la partida y envía a cada uno solo lo que puede ver — las cartas ocultas del rival nunca llegan a tu ordenador. El temporizador del turno corre en el servidor; tras un corte de conexión puedes volver a la partida.
- Juego directo con códigos: ambos juegos comprueban cada jugada; si difieren, la partida termina para los dos con el mensaje «algo no cuadra» (no se banea a nadie). Las versiones anteriores no pueden jugar con esta.

## [0.26.1] - 2026-10-15

### Corregido
- En el juego descargado para Windows, macOS, Linux y Android, «Partida en línea» ahora funciona: ahí se puede jugar por un servidor de juego. El juego directo con códigos sigue solo en la versión del navegador.

## [0.26.0] - 2026-10-15

### Añadido
- Un servidor de juego (experimental, opcional): Partida en línea → «Por un servidor de juego». Una cuenta con contraseña, partidas normales y clasificatorias (los 25 rangos de 2014 y Leyenda, estrellas, una temporada nueva cada mes; una puntuación oculta busca un rival parejo), la Arena hasta 12 victorias o 3 derrotas, amigos por etiqueta, mensajes, invitaciones a una partida amistosa y bloqueo. El servidor comprueba cada jugada con las reglas del propio juego. La dirección del servidor está en Ajustes → «Servidor de juego» (ws://localhost:7377 por defecto). El servidor (Rust, carpeta server/) no está alojado en ningún sitio: lo ejecutas tú; cada versión incluye el servidor para Windows, macOS y Linux. El juego directo con códigos sigue igual.

## [0.25.1] - 2026-10-15

### Corregido
- Los secretos del rival se muestran en la parte superior de su retrato, como los tuyos (antes, debajo).

## [0.25.0] - 2026-10-15

### Añadido
- Compilaciones para todas las plataformas: cada versión tiene una publicación en GitHub con el juego para Windows (.exe), Linux (.AppImage), macOS (.zip), Android (.apk) y la versión web (.zip). El sitio enlaza: «Descargar el juego».

## [0.24.1] - 2026-10-12

### Cambiado
- Los mazos básicos salen de las listas de mazos: cada clase tiene un mazo clásico. Un mazo básico aparece solo para una clase sin mazo clásico (ahora ninguna). Los mazos básicos sin cambios salen una vez de los mazos guardados; los cambiados se quedan.

## [0.24.0] - 2026-10-12

### Añadido
- Ajustes → Conjunto musical: generada o libre (CC0) — música de taberna medieval de RandomMind: «Minstrel Dance» en el menú, «The Old Tower Inn», «King's Feast» y «The Bard's Tale» en la partida. Los sonidos siguen siendo los generados.

## [0.23.3] - 2026-10-12

### Cambiado
- El mulligan como en el original: las cartas elegidas vuelan al mazo, las nuevas ocupan su lugar y se quedan delante de ti («Esperando al rival…»); cuando el rival ha elegido, al segundo jugador le aparece la Moneda al lado, luego todas las cartas bajan a la mano en el mismo orden y solo entonces se roba la carta del primer turno. La mano bajo la pantalla de mulligan no se muestra.
- El botón del rastreador de mazo está bajo el botón del menú y ya no tapa los cristales de maná del rival.

## [0.23.2] - 2026-10-12

### Cambiado
- Una carta con Combo jugable en la mano brilla en amarillo en vez de verde cuando ya se jugó una carta este turno (su Combo se activará).
- La Moneda siempre llega con su propia animación — gira con luz dorada y va a la mano —, también cuando el rival terminó el mulligan más tarde, y para los dos jugadores.

## [0.23.1] - 2026-10-12

### Corregido
- El botón que silencia al rival muestra el estado: «Silenciar», y «Activar sonido» mientras el rival está silenciado.

## [0.23.0] - 2026-10-12

### Cambiado
- Mulligan: tras «Confirmar», las cartas nuevas llegan a la mano al momento, sin esperar al rival, y ocupan el lugar de las cambiadas — la mano conserva el orden de la pantalla de mulligan; luego «Esperando al rival…». En línea todo sigue sincronizado: el barajado del mulligan usa el flujo aleatorio propio de cada jugador.
- El temporizador del mulligan en línea no tiene mecha: en los últimos 10 segundos aparecen números rojos bajo «Confirmar».
- Lo que señala el rival ya no apaga tu propio brillo: el verde o el amarillo se mantiene, con un leve anillo rojo por fuera.
- Una carta quemada por mano llena arde solo con el shader, sin los triángulos que suben.

## [0.22.0] - 2026-10-12

### Añadido
- Una cola de órdenes: la siguiente jugada se puede dar sin esperar a que termine la animación anterior — jugar una carta, atacar, usar el poder de héroe, terminar el turno. Las órdenes esperan en cola (marcadas en amarillo) y se cumplen de una en una tras las animaciones, en orden; si una orden es posible se comprueba después de las que ya esperan. Si una orden se vuelve imposible (el turno terminó), la cola se cancela con un aviso. El tutorial no tiene cola.

### Cambiado
- La mecha del turno arde sin la línea punteada de ceniza detrás.

## [0.21.1] - 2026-10-12

### Cambiado
- Partida en línea: todo lo que señala el rival brilla en rojo — esbirros, héroes, poderes de héroe, armas, secretos y la carta levantada en su mano (antes solo los esbirros, en blanco).

## [0.21.0] - 2026-10-12

### Añadido
- Reglas de la Arena: antes de los héroes, el anfitrión elige para ambos «Un mazo para toda la Arena» o «Un mazo nuevo en cada partida»; el segundo tiene un ajuste «Los jugadores pueden conservar su mazo en vez de elegir de nuevo». Si está activo, tras cada partida cada uno elige «Armar un mazo nuevo» o «Conservar mi mazo», y el rival ve que el jugador está decidiendo. El invitado espera la elección y ve las reglas; el marcador se ve durante una nueva selección.

### Cambiado
- Arena: las cartas legendarias salen el doble (2 % en una elección normal, 8 % en las elecciones 1, 10, 20 y 30), las épicas una vez y media más (7,5 % y 27 %).

## [0.20.1] - 2026-10-12

### Cambiado
- Las imágenes del resultado están comprimidas: la descarga vuelve a unos 61 MB (64 MB en 0.20.0).

## [0.20.0] - 2026-10-12

### Añadido
- La Arena con un amigo en línea: Partida en línea → Arena. Cada uno toma uno de tres héroes y arma 30 cartas como en la Arena de 2014: tres cartas de una rareza por elección (básicas y comunes cuentan como una), rara o mejor en las elecciones 1, 10, 20 y 30, cartas de clase una vez y media más frecuentes, sin límite de copias. La lista del mazo a la derecha, la curva de maná abajo a la izquierda, el progreso del rival arriba a la derecha (héroe elegido o no, cartas, listo; nunca el héroe ni las cartas). Cuando los dos pulsan «Listo», empieza una serie a tres victorias; tras cada partida, el vestíbulo con el marcador; se puede rendirse en la Arena o salir al menú en cualquier momento.
- El resultado de una partida desde tu lado — ¡Victoria!, Derrota o Empate — sobre una imagen semitransparente (en línea antes decía «Gana el jugador N»).

### Comprobado
- Empate: un Fuego infernal que mata a los dos héroes da empate, y los dos héroes se hacen añicos.

## [0.19.5] - 2026-10-12

### Corregido
- Sitio: la sección de código abierto mostraba «{tests}» en lugar del número de pruebas.

## [0.19.4] - 2026-10-12

### Añadido
- Un enlace al sitio en Telegram, WhatsApp, Discord, Slack y otras mensajerías muestra una vista previa con la captura principal del juego (una partida), el título y una descripción.

## [0.19.3] - 2026-10-12

### Añadido
- Sitio: la versión del juego y un bloque «Novedades» (las últimas entradas del registro en el idioma de la página), una sección «En la partida», preguntas y respuestas (requisitos, móviles, dónde se guardan los mazos, jugar sin conexión, instalar como aplicación, qué envía el juego en línea, cómo informar de un error), una sección de código abierto; el enlace al registro abre el idioma de la página; en el móvil la página ya no se desplaza de lado.

## [0.19.2] - 2026-10-12

### Cambiado
- El sitio y el README coinciden con el juego: entrenamiento con elección de mazo y héroe del bot, diez mazos Classic famosos, el repetidor del juego en línea, herramientas de depuración en Ajustes, emoticonos con las palabras de los héroes, juegos de ilustraciones y reversos; los pasos en línea usan los nombres de los botones del juego; se quitan afirmaciones viejas (ningún servidor, todo el arte dibujado por código).

## [0.19.1] - 2026-10-12

### Cambiado
- Sitio: capturas nuevas (historial por turnos, rastreador de mazo, lecciones antes de las misiones, herramientas de depuración; la página rusa muestra capturas en ruso), textos al día y tamaño de la descarga (unos 61 MB). En el móvil, un toque amplía una carta del abanico y un doble toque le da la vuelta.

## [0.19.0] - 2026-10-12

### Añadido
- En el primer arranque el juego pide elegir el idioma; el del sistema aparece resaltado.

## [0.18.5] - 2026-10-12

### Cambiado
- El daño aleatorio a varios objetivos (Misiles Arcanos, Ira vengativa, Bombardero loco, Disparo múltiple, Relámpago bifurcado, etc.) vuela proyectil a proyectil; la salud del objetivo baja con cada impacto.

## [0.18.4] - 2026-10-12

### Añadido
- Esquivo: el esbirro está envuelto en una neblina dorada que brilla, y la palabra tiene su ventanita (hechizos y poderes de héroe no pueden elegirlo como objetivo).

## [0.18.3] - 2026-10-12

### Añadido
- Las cartas quemadas (mano llena) y el daño por fatiga aparecen en el historial de la izquierda: una casilla propia con imagen y explicación al pasar el ratón.

### Corregido
- Tutorial: no se puede atacar al Cronista Cho mientras tenga esbirros.

## [0.18.2] - 2026-10-12

### Cambiado
- Se quitó la síntesis de voz: el juego ya no lee en voz alta nombres ni emoticonos; se quitaron los ajustes Voz y Habla. Las frases de los héroes salen como texto en bocadillos con la punta hacia el héroe.

### Corregido
- Una casilla marcada perdía su fondo bajo el ratón.

## [0.18.1] - 2026-10-12

### Añadido
- Editor de escena: zonas de Secretos y Arma, elegir quién juega primero y fichas en la lista de cartas.

## [0.18.0] - 2026-10-12

### Cambiado
- Las herramientas de depuración pasaron a los ajustes y son una pantalla con pestañas: «Escena» (montar una escena con el ratón: héroes, maná, daño, armadura, mano, tablero, mazo; el JSON al lado; el modo con botones de opción), «Prueba de interacciones» (escenarios listos para cada una de las 534 cartas, 1108 en total: eliges carta y escenario y se juega en una partida real con todos los efectos y sonidos), «Prueba de cartas» y «Prueba de efectos».

## [0.17.1] - 2026-10-12

### Añadido
- Al perder, el retrato del héroe estalla en pedazos.
- Los símbolos de rayo y veneno están quietos y destellan con un sonido suave cuando se activa su efecto.

### Corregido
- Tutorial: «Siguiente misión» abre las explicaciones en una pantalla propia; la pantalla de recompensa ya no bloquea.

## [0.17.0] - 2026-10-12

### Añadido
- El historial de la izquierda está separado por turnos («Turno N» en el color del jugador); al pasar el ratón sobre una acción se ve qué hizo y a quién: daño, sanación, mejoras, congelación, silencio, muertes, invocaciones, armas equipadas y los gritos de batalla y últimos alientos que desencadenó. Las cartas ocultas del rival siguen ocultas.
- El rastreador de mazo tiene su propio botón junto al menú: «Tu mazo» con imágenes, ×2, cartas agotadas atenuadas y la probabilidad de robar cada carta; «Jugado por el rival», una lista que crece con ×2.

## [0.16.2] - 2026-10-12

### Corregido
- Tutorial: tras una victoria, «Siguiente misión» abría las explicaciones bajo la pantalla de recompensa y la pantalla se bloqueaba.

## [0.16.1] - 2026-10-12

### Añadido
- Bajo el botón «Fin de turno»: el tiempo de partida y, en línea, el tiempo que queda del turno.
- Todo lo de la mesa se ilumina bajo el ratón; un arma se da la vuelta cuando no es el turno de su héroe.
- Esbirros y héroes dicen sus frases (al jugarse, atacar, morir, emoticonos, inicio de partida, rendirse) cuando hay grabación; los emoticonos de los héroes, con sus propias palabras.

### Cambiado
- La mecha del temporizador es un cordel trenzado con una brasa, chispas y humo.
- Una carta quemada arde desde los bordes con un borde incandescente.
- Un golpe al héroe: número de daño más grande; más de 5 de daño sacude más fuerte con un sonido grave.
- Un héroe que puede atacar brilla más.

## [0.16.0] - 2026-10-11

### Añadido
- Menú principal: Jugar abre un submenú con juego en línea, entrenamiento y tutorial.
- Entrenamiento por pasos: elegir un mazo de una lista con retratos de héroes (o ir a los mazos), luego el rival en una cuadrícula de 3×3, luego Jugar.
- Juego en línea por pasos: nombre, mazo, Crear partida o Unirse; los códigos tienen un botón Copiar al lado.
- Tutorial: misiones con los retratos de los jefes; antes de cada misión, explicaciones ilustradas de sus nuevos conceptos (partes de una carta, combate, maná, hechizos, grito de batalla, provocar, cargar, último aliento, poder de héroe, congelar, armas).
- Colección y mazos en una sola pantalla: todas las cartas a la izquierda con pestañas de clase, filtros de tipo, coste, rareza y búsqueda; los mazos a la derecha con copiar, exportar y borrar; un mazo se edita en el mismo sitio.

### Corregido
- Juego en línea: un repetidor TURN para redes sin camino directo; el invitado espera hasta 4 minutos la respuesta del anfitrión y renueva los candidatos de conexión todo ese tiempo (antes el navegador se rendía a los pocos segundos).

## [0.15.3] - 2026-10-11

### Añadido
- La pantalla de carga muestra la versión del juego.

## [0.15.2] - 2026-10-11

### Cambiado
- Los emblemas de clase son simples y planos; la espada de la gema de ataque es más corta, apunta arriba a la derecha y se ve la empuñadura abajo a la izquierda; el rayo bajo el retrato es la mitad de grande; el frasco de veneno es verde, más pequeño y quieto.
- Silencio: cintas rosas brillantes rodean el retrato.
- Último aliento: la calavera crece desde el esbirro y sube.
- Un esbirro con grito de batalla primero ocupa su sitio y luego la flecha al objetivo sale de él; el clic derecho o llevar la flecha de vuelta a la mano cancela, y la carta vuelve a la mano.

### Corregido
- Las chispas de daño con hechizos a veces se detenían.

## [0.15.1] - 2026-10-11

### Cambiado
- Las gemas de maná, salud, ataque, armadura y durabilidad son más pequeñas y lisas en el centro para leer mejor los números; las marcas bajo el retrato son más pequeñas.

## [0.15.0] - 2026-10-11

### Añadido
- Imágenes de interfaz pintadas: cristal de maná, gota de salud, gema de ataque con espada, escudos de armadura y durabilidad, escudo de Provocar, calavera y huesos, frasco de veneno, rayo, emblemas de clase, una imagen para la fatiga.
- Los esbirros venenosos (Cobra emperador, Asesina paciente) llevan un frasco de veneno.
- Una ventanita de palabra clave para Enfurecer.
- La carta de un esbirro silenciado muestra su texto tachado con una cruz roja al pasar el ratón.
- La sobrecarga se ve enseguida: candados naranjas sobre los cristales para el próximo turno; un cristal bloqueado muestra un candado en vez de una cruz.
- Una carta creada por una carta en la mesa (Archimago Antonidas, Ysera) vuela desde ella a la mano.

### Cambiado
- Los brillos (jugable, seleccionado, objetivo) quedan siempre fuera de todos los efectos de una carta.
- Viento furioso: ráfagas en una órbita inclinada, por detrás y por delante de la carta.
- Sigilo: una neblina a través de la que se adivina la imagen; Congelado: una capa de escarcha y un borde helado.
- Los secretos sobre el retrato del héroe son redondos: morados para el mago, verdes para el cazador, amarillos para el paladín.
- Las gemas de rareza son redondas, con sombra y brillo.
- El dragón de un esbirro legendario cubre solo la parte superior del óvalo.

## [0.14.1] - 2026-10-11

### Cambiado
- El dragón de un esbirro legendario en la mesa se enrosca alrededor del óvalo del retrato.

### Corregido
- En el navegador, el primer Cmd/Ctrl+V no pegaba nada en lugar del código copiado (código de un amigo, importar mazo).
- Juego en línea: el tiempo con la pestaña oculta ya no corta la espera de la conexión.
- Una carta de la mano se puede coger pulsando bajo la carta levantada, donde estaba.
- Las ventanitas de palabras clave vuelven a aparecer al pasar sobre una carta de la mano.

## [0.14.0] - 2026-10-11

### Añadido
- 10 mazos clásicos listos en el menú de mazos: Control Warrior, Midrange Shaman, Midrange Druid, Control Priest, Miracle Rogue, Midrange Paladin, Handlock, Freeze Mage, Midrange Hunter, Zoolock. Los jugadores con mazos guardados los reciben una vez.

## [0.13.0] - 2026-10-11

### Añadido
- Mulligan: las cartas cambiadas vuelan al mazo, las nuevas ocupan su lugar, la moneda aparece girando con luz dorada y luego toda la mano baja. Las cartas marcadas para cambiar llevan un sello rojo con una cruz blanca.
- Fatiga: una carta oscura con una calavera y su daño vuela del mazo vacío al héroe.
- Una carta quemada (mano llena) se muestra y arde en llamas.
- Al pasar sobre un mazo también se ve cuántas cartas tiene ese jugador en la mano.

### Cambiado
- El maná que gastaría la carta bajo el ratón pulsa claramente, si hay suficiente.
- El brillo de cartas y botones jugables es más estrecho y más intenso en el borde.

## [0.12.2] - 2026-10-11

### Cambiado
- Las cartas jugables, los esbirros, el poder de héroe y el botón «Fin de turno» tienen un brillo suave y pulsante en lugar de un contorno.

## [0.12.1] - 2026-10-11

### Añadido
- Al pasar el ratón sobre una carta de la mano parpadean los cristales de maná que gastaría, si se puede jugar.

## [0.12.0] - 2026-10-11

### Añadido
- Efectos en la mesa: hechizos, gritos de batalla, últimos alientos y efectos de inicio y fin de turno lanzan proyectiles desde su origen a cada objetivo. Al impactar, cada esbirro y héroe muestra lo que le pasa: una explosión por daño, chispas por sanación, flechas por mejora o penalización, un destello por una palabra clave nueva, hielo, un anillo de silencio, humo de transformación, un portal de invocación, una calavera de último aliento, un destello de grito de batalla, un remolino al cambiar de control, un escudo de armadura.
- Los números que cambian en las cartas crecen un momento con su gema.
- La raza de la carta (Bestia, Demonio, Dragón, Múrloc, Robot, Tótem, Pirata, No-muerto) en una placa abajo de la carta.
- Un esbirro inmune brilla en blanco con chispas girando a su alrededor.

### Cambiado
- El escudo de Provocar sigue el contorno del retrato.
- «Tu turno» aparece después de los efectos de fin de turno.

## [0.11.0] - 2026-10-11

### Añadido
- Seis reversos de carta para elegir en los ajustes: Clásico, Horda, Druida, Arcano, Oro, Noche.
- Laboratorio de efectos en la mesa de depuración: cualquier carta en la mesa y en la mano con sus ventanitas; palabras clave, mejoras, penalizaciones, auras, daño, silencio, sueño, cambios de coste y brillos se activan y desactivan en cualquiera de los 8 idiomas.

### Cambiado
- La mesa cambia en el momento del golpe: los números, los escudos y las muertes se ven cuando el atacante toca su objetivo o llega el proyectil del hechizo, no antes. Un esbirro que muere se desvanece con sus últimos números.

### Corregido
- En la versión web había un rectángulo blanco en lugar del dragón sobre el título del menú.
- Las cartas de la página del juego las dibuja el propio juego y se ven como en el juego.

## [0.10.0] - 2026-10-11

### Añadido
- Cada carta tiene ahora su propia imagen generada.
- El texto de las cartas está maquetado a mano para cada carta en cada idioma: las líneas, el tamaño de letra y la posición. Una comprobación asegura que ningún texto se sale del marco ni pisa las gemas; las líneas son equilibradas, los números van con su palabra y las palabras clave no se cortan.
- Laboratorio de cartas (en la mesa de depuración): una carta en los 8 idiomas a la vez con sus marcos y una lista de problemas; los tamaños, la posición y las líneas se pueden cambiar y guardar.
- Los esbirros muestran sus cambios en ventanitas: mejoras con la carta que las dio, auras, valores fijados, palabras clave obtenidas, Congelado, Silenciado. Ventanitas de palabras clave también en la colección y al crear mazos.
- Cartas legendarias: un friso dorado y recto con un dragón a lo largo del borde superior de la carta.
- La pantalla de carga con el aspecto actual del menú.

### Cambiado
- La espada detrás de la gema de ataque sobresale arriba a la izquierda, fuera del borde de la carta, lejos del texto.
- Más contraste en los números de las cartas, sobre todo en valores mejorados y dañados.

### Corregido
- El texto francés de algunas cartas mostraba «|4(point,points)» en lugar de «point» o «points».
- En la página del juego, la última letra del título ya no se corta.

## [0.9.0] - 2026-10-12

### Añadido
- Menú principal: un fondo de taberna generado con un zoom lento, chispas voladoras, un título dorado vectorial con un dragón y un destello que recorre el texto; los botones aparecen uno tras otro.
- Fondos generados: la partida se juega sobre un tablero de piedra en una mesa de taberna, la elección de mazo y la colección están en una biblioteca de taberna, y el resto de pantallas, en una taberna oscurecida.
- Fuente Alegreya para la interfaz (latino, cirílico, griego) y botones de madera al estilo de la taberna, con esquinas redondeadas y marco dorado; campos de entrada redondeados, deslizadores dorados.
- Los textos de las cartas siempre caben en el marco: el tamaño de la fuente se ajusta midiendo para cada carta y cada idioma. Palabras clave en negrita.
- Cuadros con la explicación de las palabras clave junto a la carta ampliada.
- Una espada detrás de la piedra de ataque, un pequeño dragón generado en las cartas legendarias.
- El poder de héroe se da la vuelta tras usarse; el botón «Finalizar turno» brilla en verde cuando no quedan jugadas.
- Filtro de rareza en la colección y al crear mazos.
- Listas de mazos como en el original: una franja con el retrato del héroe tras el nombre del mazo, una franja con la ilustración de la carta en la lista de cartas del mazo, el coste en un cristal, el llenado del mazo como una barra.
- El registro de cambios se abre en el idioma del juego.
- El juego se puede instalar como aplicación (PWA) y jugar sin conexión tras la primera carga.
- En la página del juego, las capturas de pantalla están en inglés.

### Corregido
- Las intenciones repetidas o demasiado frecuentes del rival ya no sobrecargan la mesa; la carta emergente del historial no se vuelve a crear con cada movimiento del ratón; la confirmación del mulligan cede ante el temporizador y la pérdida de conexión; una carta arrastrada permanece sobre la mesa.

## [0.8.1] - 2026-10-11

### Corregido (tras la revisión)
- En las partidas en línea, el temporizador podía terminar por sí solo un turno nuevo mientras aún se reproducía la animación del turno del rival.
- El clic derecho durante el arrastre de una carta lo cancela sin errores.
- Las cartas de la mano ya no se dibujan por encima de los ajustes, el menú, el mulligan y la pantalla de fin de partida.
- Un esbirro devuelto a la mano o transformado cambia en su sitio, en lugar de «morir» y aparecer con una carta nueva del mazo.

## [0.8.0] - 2026-10-11

### Añadido
- Mesa como en el original: esbirros ovalados con piedra de ataque y gota de salud, escudo de piedra de provocar, dragón dorado sobre los legendarios, marcos de cartas con cinta de nombre y pergamino, retratos de héroe en arco con el emblema de la clase.
- Efectos animados en la mesa: Viento furioso, escudo divino, embozo, congelación, sueño, activadores, último aliento, auras, enardecimiento, daño de hechizos, silencio.
- Arrastrar cartas: la carta sigue al cursor, los esbirros se apartan para dejar sitio donde se insertará, flechas curvas para hechizos, ataques y poder de héroe. Seleccionar con clics también funciona.
- Animaciones: robar una carta del mazo, jugar una carta (la carta del rival se da la vuelta a mitad de camino), vuelo de hechizos, ataque de esbirros y del héroe, poder de héroe, muerte, vuelta a la mano, mulligan, revelación de un secreto, cartel «Tu turno», frases con el héroe «hablando». El bot espera a que terminen las animaciones.
- Mano en abanico: la carta bajo el cursor se levanta y se agranda.
- Mazo junto al héroe: el grosor depende del número de cartas, el número exacto aparece al pasar el cursor.
- Menú de engranaje en la esquina superior derecha: historial, rastreador de mazo, ajustes, rendirse. Emotes con clic derecho sobre tu héroe, «Silenciar» sobre el héroe del rival.
- Barra de historial a la izquierda: imágenes de las cartas jugadas, la carta al pasar el cursor, el historial de texto al hacer clic.
- En las partidas en línea se ve adónde mira el rival: la carta levantada en su mano, su flecha roja, el esbirro resaltado.
- Imágenes de cartas: ilustraciones generadas (Codex local), arte original (solo para el juego local) y conjuntos propios: cualquier carpeta en `art/`; se elige en los ajustes. Donde no hay imagen, arte dibujado, distinto para cada carta.
- Ajuste de velocidad de las animaciones: de normal a 4 veces más rápido.
- Mazo básico para cada héroe en el primer inicio.
- Iconos de clase en la colección, en la elección de héroe y de rival; los filtros de coste son cristales de maná.
- Página del juego en 8 idiomas, con imágenes de cartas, retratos de héroes, abanico de cartas, chispas y contadores.

### Cambiado
- Música nueva al estilo de una taberna: laúd y arpa pulsados, flauta, pad, bajo, pandero y shaker, eco y reverberación. El menú es un vals tranquilo, en combate hay tres temas distintos de 60 a 90 segundos. Cada partida empieza con un tema distinto del anterior y, al acabar el tema, suena el siguiente.
- Cristales de maná en lugar del texto «Maná 3/5».

## [0.7.0] - 2026-10-11

### Añadido
- Página del juego en GitHub Pages: https://pycz2.github.io/classichs/ — cabecera animada, características, galería de capturas de pantalla, ruso e inglés; el juego se puede iniciar directamente en la página.
- `README.md` con capturas de pantalla, características, compilación y estructura del proyecto.
- `tools/build_site.sh`: compilación del sitio y publicación en la rama `gh-pages`.

### Cambiado
- El ejemplo en la mesa de depuración es una posición de escaparate: secreto, arma, provocar, esbirros legendarios, mano llena.
- Las frases en ruso del jefe de la primera misión usan el nombre oficial «Hogger».

### Corregido
- Los símbolos que no estaban en la fuente se mostraban como cuadrados: los iconos de esbirros (último aliento, activador, silencio) ahora son vectoriales y la flecha es ASCII. Una prueba comprueba que la fuente contiene todos los símbolos de la interfaz y de las traducciones.

## [0.6.0] - 2026-10-11

### Añadido
- Interfaz en 8 idiomas: English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski. El idioma por defecto es el del sistema; el cambio de idioma en los ajustes es inmediato, sin reiniciar.
- Pantalla de ajustes (desde el menú y desde la partida): idioma, volumen de música, sonidos y voz, locución, sacudida de pantalla, pantalla completa, nombre del jugador.
- Arte vectorial para cada carta, héroe y poder de héroe: motivo según el nombre, la raza, el tipo y la clase (fuego, hielo, yeti, oveja, múrloc, arma y otros).
- Sonidos de los eventos de la mesa y dos melodías (menú y combate); todos los sonidos son sintetizados, sin archivos externos.
- Locución con la voz del sistema en el idioma de la interfaz: nombres de esbirros legendarios y de héroes nuevos, emotes, frases de los jefes del tutorial.
- Registro de cambios: al hacer clic en la versión en la esquina del menú se abre todo el historial de cambios del juego.
- Rastreador de mazo en la partida: tu mazo, las cartas restantes con la probabilidad de robar cada una a continuación, las cartas que ha jugado el rival. Cada vista se puede ocultar; la elección se recuerda.
- Temporizador de turno en las partidas en línea: 75 segundos, en los últimos 15 segundos arde la mecha; al agotarse el tiempo, el turno termina solo.

### Cambiado
- El historial de turnos marca el inicio del turno por evento y no por texto; el panel del historial no salta hacia abajo mientras el jugador lee entradas antiguas.
- Los motivos de desincronización y el nombre de jugador por defecto se traducen.

### Corregido
- El botón «Rendirse» no se convertía en «Menú» tras el fin de la partida.

### Corregido (tras la revisión)
- El historial de turnos muestra los turnos nuevos tras abrirse.
- El cambio de idioma en la partida cambia también los títulos del rastreador de mazo y del historial, el nombre del bot y las ventanas abiertas.
- Los textos largos de las cartas ya no se salen del marco.

## [0.5.0] - 2026-10-11

### Añadido
- Tutorial: seis misiones con Jaina Valiente, como en el original — Hogger, Molino Tormenta de Maná, Eremita Cho, Rey Mukla, Hemet Nesingwary, Illidan Tempestira.
- Pistas paso a paso, frases de los jefes, reglas de las primeras misiones (no se puede perder, no se puede terminar el turno con maná o ataque sin gastar), el poder de héroe se desbloquea en la quinta misión.
- Cartas de los jefes del tutorial: ¡Hogger MACHACA!, Barril, Pisotón, Voluntad de Mukla, Transcendencia, Llamas de Azzinoth, Ráfaga de llamas y otras.
- Pantalla de recompensa tras la victoria; el progreso del tutorial se guarda y las misiones superadas se pueden rejugar.

## [0.4.0] - 2026-10-11

### Añadido
- Partida en línea en el navegador sin servidor propio: WebRTC directamente entre navegadores, STUN público de Google. El anfitrión crea un código de invitación, el invitado responde con un código de respuesta; los códigos se envían por cualquier mensajero.
- Sincronización de la partida: ambas partes comprueban el estado del juego tras cada turno; si hay discrepancia, versión del juego incorrecta o corte de la conexión, se muestra un mensaje claro.
- Nombre del jugador (lo ve el rival), 6 emotes y el botón «silenciar al rival».

### Corregido (tras la revisión)
- En las partidas en línea, ambos jugadores eligen el mulligan a la vez.
- Conexión más fiable entre redes distintas: el juego espera a que el navegador encuentre la dirección externa; hay un tiempo de espera de conexión con una pista.
- Mensajes claros: «el rival se ha ido», «otra versión del juego», «datos de cartas distintos», «desincronización».
- Los emotes no se pueden enviar más de una vez cada 1,5 segundos; «silenciar» oculta al instante el emote mostrado.

## [0.3.0] - 2026-10-11

### Añadido
- Colección: las 382 cartas, páginas de 8 cartas, pestañas de clases, filtro por coste, búsqueda, carta ampliada al pasar el cursor.
- Mazos: cantidad ilimitada, creación, edición, copia, eliminación; reglas de Hearthstone (30 cartas, 2 copias, 1 legendaria, solo de tu clase y neutrales).
- Los mazos se guardan en el navegador y permanecen tras reiniciar; un archivo dañado no se pierde, sino que se aparta en `decks.bad.json`.
- Códigos de mazo de Hearthstone: exportación en formato Classic; importación de códigos de formatos Classic, Standard y Wild, incluidos mazos antiguos de 2014–2016 con cartas originales y texto copiado del cliente.
- Entrenamiento: elección de tu mazo; un mazo incompleto no se puede iniciar.

### Corregido (tras la revisión)
- El error de importación de un código se muestra en la ventana de importación.
- Un mazo con una carta desaparecida se abre y se edita; el jugador se entera si el archivo de mazos estaba dañado (se guarda una copia).
- Se importan códigos de mazo con otras imágenes de héroe (Magni, Medivh, etc.) y códigos de texto con título en la primera línea.
- El mazo se guarda tras cada cambio, y no solo con el botón «Done».

## [0.2.0] - 2026-10-11

### Añadido
- Menú principal, elección de clase para entrenar, mazos básicos de las nueve clases.
- Mesa de juego: héroes, poderes de héroe, armas, secretos, mesas, manos, maná; mulligan, Elige uno, elección de Rastrear, pantalla de fin de partida.
- Control con el ratón: carta → opción → lugar en la mesa → objetivo; ataque; poder de héroe; pista con carta ampliada.
- Efectos sencillos: números emergentes de daño y curación, sombra del esbirro caído, sacudida de pantalla ante daño fuerte.
- Bot de entrenamiento: prueba acciones sobre una copia de la partida y elige la mejor.
- Historial de turnos durante la partida: todos los turnos desde el principio, sin límite de longitud; las cartas robadas por el rival están ocultas.
- Mesa de depuración: escenario en JSON, búsqueda de carta y adición a la mano, a la mesa o al mazo; partida contra el bot o por ambos bandos; botón «Posición → JSON».

### Corregido (tras la revisión)
- Se puede colocar un esbirro entre otros haciendo clic en el esbirro contiguo.
- El historial no muestra al rival las cartas descartadas por Rastrear.
- La mesa de depuración informa de tipos de campo erróneos en el escenario y no inicia una partida rota.
- Rendirse requiere confirmación.
- El bot piensa más rápido en posiciones grandes.

### Corregido
- El secreto cuenta como hechizo: lo ven Vermis de maná, Archimago Antonidas, Piromántico salvaje, Subastador de Gadgetzan, Profesora violeta, Adicta al maná; Contrahechizo cancela el secreto.
- Demencia oscura: el esbirro robado puede atacar aunque hubiera atacado en el turno anterior de su dueño.
- Rastrear no descarta cartas que el jugador no ha visto.
- Mulligan: el resultado no depende del orden en que los jugadores confirmaron su elección (importante para las partidas en línea).
- Se puede rendirse en cualquier momento, también durante el turno del rival y durante el mulligan.
- Los escenarios conservan el coste de las cartas en la mano, el estado del héroe y el contador de esbirros jugados; un error en el escenario da un mensaje, no un fallo.
- Engendro de luz no depende del orden de las auras; Embozo no quita el Sigilo propio del esbirro; Trampa con culebras no se activa con la mesa llena.
- Una acción incorrecta (por ejemplo, de la red) se rechaza sin cambiar el estado.

## [0.1.0] - 2026-10-11

### Añadido
- Esqueleto del proyecto Godot 4.7 y ejecutor de pruebas.
- Datos de 382 cartas coleccionables del formato Classic (junio de 2014), fichas y cartas del tutorial en 14 idiomas.
- Motor: inicio de partida, mulligan, La moneda, turno, maná, Sobrecarga, Fatiga, quema de cartas, deshielo de Congelado.
- Motor: historial completo de la partida (`history`): cada acción y todos sus eventos desde el inicio.
- Motor: jugar cartas, Grito de batalla, Combo, Elige uno, secretos, armas, ataques, Provocar, Sigilo, Viento furioso, poder de héroe, lista de acciones legales.
- Motor: escenarios: montar cualquier posición desde JSON y guardar la posición actual en JSON (base de la mesa de depuración).
- Cartas: poderes de héroe de las 9 clases, ¡INFIERNO!, Púa mental, Despedazamiento mental, La moneda.
- Cartas: neutrales Basic (43).
- Cartas: neutrales Classic COMMON (40).
- Cartas: neutrales Classic RARE (36).
- Cartas: neutrales Classic EPIC (11).
- Cartas: neutrales legendarias, de recompensa y de promoción (27) y sus fichas: Plátanos, cartas Dream, Power Chord, inventos de Gelbin, Tótem sanador.
- Cartas: Druida (25) y variantes de Elige uno.
- Cartas: Cazador (25), secretos de cazador, Rastrear.
- Cartas: Mago (25), secretos de mago.
- Cartas: Paladín (25), secretos de paladín.
- Cartas: Sacerdote (25).
- Cartas: Pícaro (25), Combo.
- Cartas: Chamán (25), Sobrecarga.
- Cartas: Brujo (25), Lord Jaraxxus.
- Cartas: Guerrero (25). Las 382 cartas coleccionables del formato Classic están implementadas.
- Comprobación de completitud: cada carta con efecto tiene su gancho; 1000 partidas aleatorias sin errores; el motor funciona en la compilación web, el hash coincide con el nativo.
