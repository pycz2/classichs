# Dziennik zmian

Format: [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/). Wersjonowanie: [SemVer](https://semver.org/lang/ru/).

## [Unreleased]

## [0.81.0] - 2026-12-11

### Dodano
- Wnęka pustej talii świeci: równa pomarańczowa magma pod lekką mgiełką, jasna drżąca krawędź i miękkie światło, które wychodzi z wnęki. Ogień powoli się rozpala, gdy ktoś dobiera ostatnią kartę, i gaśnie, gdy karta wraca do talii.
- Szybkość animacji w Ustawieniach można teraz także zmniejszyć: 0,75x, 0,5x lub 0,25x.

### Zmieniono
- Talie leżą we wnękach przy prawej krawędzi stołu, w perspektywie, jak w oryginale, a karty mają zaokrąglone rogi.
- Dobrana karta wychodzi z wnęki rewersem do ciebie, prostuje się nad nią i dopiero wtedy leci: twoja po drodze odwraca się do ciebie awersem, a karta przeciwnika leci do niego rewersem. Karta, która trafia do talii, robi to samo w odwrotnej kolejności, a karta zmęczenia też wychodzi z pustej wnęki.
- Lont tury to malowany sznur z cieniem: wychodzi spod przycisku „Koniec tury” i pali się w jego stronę, z tlącym się żarem, małym płomieniem, iskrami, dymem i popiołem. Gdy ogień dociera do przycisku, słychać wybuch, przycisk obraca się na turę przeciwnika, a stół się trzęsie, razem z plamami obrażeń, wyskakującymi liczbami i lecącymi kartami.
- Herb klasy pod portretem bohatera jest w okrągłym medalionie w kolorze klasy.
- Przycisk „Koniec tury”, zegar i talie przesunięto wyżej, tak że środek przycisku leży na linii lontu. Oba paski many stoją równo jeden pod drugim, a moc bohatera i broń przeciwnika są nieco niżej.
- Podpowiedź przy talii pokazuje liczbę kart w talii i w ręce dwiema małymi ikonami z cyframi zamiast słów. Pojawia się szybciej, 0,2 sekundy po najechaniu na talię.
- Rewersy „Arkana”, „Złoty” i „Noc” są teraz malowane jak pozostałe sześć: gwiazda w pierścieniu na fiolecie, słońce na złocie, sierp księżyca z gwiazdami na ciemnym granacie.
- Kryształy many w meczu to teraz obrazki w stylu ikon gry: sześciokątne niebieskie klejnoty w brązowej oprawie. Pełny, wydany, jeszcze niezdobyty, zablokowany przeciążeniem, tymczasowy (z Monety) i taki, który wyda karta pod kursorem, wyglądają inaczej. Nad kryształami, które przeciążenie zablokuje w następnej turze, wisi mała kłódka, a liczba many obok się nie zmieniła.
- Poziomy bota narysowano na nowo w brązie: medalion w kolorze poziomu z jednym, dwoma, trzema lub czterema mieczami, a pod nim tyle samo klejnotów. Te same obrazki są na przyciskach poziomu w oknie „Dodaj boty” turnieju, a napis „Poziom” stoi nad nimi pośrodku. W Treningu tytuł „Poziom bota” też stoi pośrodku nad przyciskami poziomów.
- Lista turniejów i nagłówek turnieju pokazują nową ikonę turnieju zamiast starego pucharu.
- Kursor gry narysowano na nowo w tym samym brązowym stylu: ciemna strzałka w brązowej oprawie, bursztynowa nad przyciskami i z kartą, gdy ją trzymasz, brązowy celownik z zieloną kropką i czerwony znak zakazu. Czubek strzałki i środek celownika wskazują to samo miejsce co wcześniej, a przełącznik „Kursor systemowy” działa jak dotąd.

### Naprawiono
- Emoji widać wszędzie na czacie turniejów i w prywatnych wiadomościach. W wersji przeglądarkowej były kwadracikami: gra w przeglądarce nie ma czcionek systemowych, a czcionka gry nie miała emoji. Teraz gra ma własną kolorową czcionkę emoji, więc emoji wyglądają tak samo w przeglądarce i w aplikacji.
- W wersji przeglądarkowej emoji z systemowego panelu (na Macu Ctrl+Cmd+Spacja) trafiają teraz do wiersza wiadomości. Wcześniej wybrany znak przepadał.

## [0.80.0] - 2026-12-10

### Zmieniono
- Wszystkie ikony interfejsu narysowano na nowo w jednym stylu: grawerowany stary brąz oświetlony z lewej u góry, wiele z jednym kolorowym detalem (czerwona, niebieska lub zielona emalia, klejnot albo lakowa pieczęć). Nowe obrazki mają przyciski menu, zakładki trybów, filtry kolekcji, herby klas, gwiazdki rang, przyciski powtórek i ikony turniejów.

## [0.79.0] - 2026-12-10

### Dodano
- Kody talii z dzisiejszych stron dają się teraz zaimportować: gra rozpoznaje stare karty także po numerach ich późniejszych wznowień (zestaw Core z 2021 roku i inne). Jeśli karty nie ma w wybranej wersji gry, komunikat podaje jej nazwę.
- Eksport talii kopiuje razem z kodem listę kart w języku gry, jak w oryginale: nazwę talii, klasę, format, wersję i po wierszu na kartę. Import rozumie taki tekst.
- W treningu możesz wybrać talię bota: podstawową, losową gotową talię jego klasy albo dowolnej klasy, albo konkretną gotową talię. W formacie Standardowym bot bierze tylko talie standardowe, a wybór jest zapamiętywany.
- Twój rewers jest teraz zapisany na serwerze, jeden na konto; bez serwera obowiązuje rewers z ustawień urządzenia. W meczu przeciwnik i widzowie widzą twoje karty z twoim rewersem, a karty przeciwnika z jego własnym. Ustawienia pokazują rewers jako obrazek z nazwą w podpowiedzi, a kliknięcie otwiera okno ze wszystkimi rewersami tej wersji.
- Talia może mieć własny rewers i własny portret bohatera, ustawiane przyciskiem obok nazwy talii. Portrety (Medivh, Magni i inne) wybiera się dla każdej klasy, gdy gra ma ich obrazki. Talia bez własnych ustawień bierze twoje zwykłe.
- Gra ma własny kursor, ciemną strzałkę w złotej oprawie. Nad przyciskiem i kartą w ręce robi się bursztynowy, przy wyborze celu zmienia się w złoty pierścień, a nad tym, czego nie można wybrać, w czerwone przekreślone kółko. Przełącznik „Kursor systemowy” w Ustawieniach przywraca zwykły kursor.
- Każde trafienie pokazuje plamę z liczbą na rannym stronniku lub bohaterze. Wszystkie trafienia jednego kroku widać jednocześnie, cios w Boską tarczę pokazuje 0, a bohater z pancerzem pokazuje jedną liczbę na cały cios. Leczenie widać jako zielony błysk z „+N”.
- Muzyka legendarnego stronnika gra także wtedy, gdy wychodzi on z talii (Kaprawe Oczko po innym piracie, stronnicy z Rekrutacją). Kopie i żetony jej nie włączają.
- Pakiet mediów może się różnić między wersjami gry, więc każda wersja brzmi jak w swoim czasie: dawna kwestia Kaprawego Oczka sprzed osłabienia, Pani Bólu i Sukkub sprzed przeróbki z 2019 roku, dawne i nowe kwestie Wiedziciela Czo i Powierniczki tajemnic. Rangi nowicjuszy 50–26, rangi 25–1 i Legenda pokazują prawdziwe medale, jeśli pakiet mediów je ma.

### Zmieniono
- Talie stoją przy prawej krawędzi stołu, we wnękach ramy, jak w oryginale: talia przeciwnika nad „Koniec tury”, twoja pod nim. Karta jest widoczna w całości, rewersem do ciebie, a pasek grubości z prawej chudnie z każdym dobraniem.
- Stronnik z Okrzykiem bojowym, którego kładziesz na stół i kierujesz na cel, od początku stoi na swoim miejscu, i stamtąd wychodzi Okrzyk bojowy. Wcześniej cofał się w stronę ręki, póki działał Okrzyk bojowy.
- Na telefonie talie w „Moich taliach” nie mają już małych przycisków. Dotknięcie talii otwiera pod nią duże przyciski „Edytuj”, „Kopiuj”, „Eksportuj kod” i „Usuń”.
- Bot nie poddaje się już, gdy widzi, że przegra w następnej turze. Rozgrywa turę do końca: Prowokacja, leczenie, pancerz, usuwanie zagrożeń i własne ataki, i wybiera wariant, w którym najdłużej się utrzyma. Tak grają wszystkie poziomy.
- W grze sieciowej obaj gracze widzą ten sam stół, a także widzowie i zapis gry.
- Gry towarzyskie działają w obrębie wersji gry: jeśli znajomy jest w innej wersji, gra zaproponuje przejście do niej. Zapraszający wybiera tryb (Standardowy albo Dziki), a talie wybiera się pod ten tryb.
- Ikony są ostre na każdym ekranie: na Retinie, w dużym oknie, na 4K i w przeglądarce. Wcześniej były rozciągane i wyglądały na rozmyte.
- Gra sama dobiera rozmiar nazwy, tekstu i rasy na każdej karcie do jej wielkości na ekranie: w ręce, w kolekcji, w powiększeniu. Czcionka jest większa we wszystkich językach, wiersze mają mniej więcej równą długość, a tekst nie wchodzi na klejnoty.
- Kadr obrazka karty ustawia się teraz osobno dla historii meczów, list talii, okrągłego obrazka gracza i Tabeli wyników. Wybór okna w Studiu ma te okna.

### Naprawiono
- Jeden efekt najpierw zadaje wszystkie swoje obrażenia, a dopiero potem coś ginie. Wcześniej w wersjach gry sprzed czerwca 2015 roku Zamaszysty cios zabijał Golema zbożowego, a potem trafiał Uszkodzonego golema, który z niego wychodził; teraz ten golem przeżywa. Tak samo działają Wybuchowy strzał w tych wersjach, Oprawca z Czarnorytnych i Niszczycielskie żywioły.
- Gdy na stole jest Krysztalista Kangor, tekst zaklęć i mocy bohatera pokazuje już podwojone leczenie.
- Cienie stronników, bohaterów, mocy bohatera i broni leżą bliżej nich, a atak na karcie nie rozjeżdża się już z mieczem za nim, gdy karta się przechyla. Krawędzie podpowiedzi o słowach kluczowych nie są już ucięte. Karty zagrywane przy dobraniu i karty wzięte z talii bez dobierania zmniejszają talię we właściwym momencie.
- Portrety bohaterów na liście talii nie znikają już po długim kartkowaniu kolekcji.
- Turnieje w każdej wersji gry poza domyślną widzą teraz talie tej wersji, zamiast pisać „brak talii”. Gry botów w turniejach dzielą miejsca po równo, więc mały turniej nie czeka już, aż duży zajmie wszystkie miejsca.
- Wysyłanie zgłoszenia problemu z wiadomością głosową nie zawiesza już gry: nagranie przygotowuje się w tle, a pasek postępu pokazuje przygotowanie i wysyłanie. Wersja przeglądarkowa znów nagrywa wiadomość głosową.

## [0.78.1] - 2026-12-03

### Dodano
- Wyszukiwanie w Kolekcji i w edytorze talii znajduje karty także po rasie i słowie kluczowym. Na przykład „murlok” pokaże wszystkie murloki, a „prowokacja” wszystkie karty z Prowokacją. Nazwy działają w języku gry i po angielsku, wielkość liter i znaki diakrytyczne nie mają znaczenia, a wystarczy część słowa („murl”, „deathr”).
- Na Arenie kartę z listy talii można obejrzeć w powiększeniu z podpowiedziami: najedź na nią wskaźnikiem albo na telefonie przytrzymaj na niej palec. Działa to na lokalnej Arenie i na serwerze.
- Boska tarcza to teraz miękka złota kopuła nad stronnikiem; gdy cios zdejmuje tarczę, kopuła rozbłyska i się rozpada. Niewrażliwość otacza stronnika lub bohatera srebrno-niebieskim pierścieniem z runami. Ranny stronnik z Szałem świeci od środka na czerwono, stronnik z aurą puszcza po stole fale światła, uśpiony stronnik jest zatopiony w ciemnym bursztynie, a bohater w Postaci cienia spowity fioletowym dymem.
- Trucizna i Inspiracja mają własne znaki. Agonia nadana przez zaklęcie (Duch przodków, Dusza kniei) też pokazuje teraz czaszkę.
- Kopia karty z Echem w ręce jest blada i przezroczysta jak duch. Gdy trzymasz kartę z Dwuczarem, na jej miejscu w ręce stoi przezroczysta kopia, a prawdziwa kopia ląduje dokładnie tam.
- Po najechaniu na Zadanie bohatera obaj gracze widzą jego postęp, a przy Zadaniu łotrzyka także najczęściej zagrywane karty.
- Turniej może mieć dwa bany, a wtedy każdy przynosi o dwie talie więcej. Kostka obok nazwy turnieju wymyśla nazwę z trzech losowych angielskich słów, a godzinę startu można teraz przesuwać także o minutę.

### Zmieniono
- Dziką talię oplata malowany bluszcz z kępkami liści w rogach i miękkim cieniem. Tak wyglądają wiersze talii, nagłówek edytora, szablony oraz talie na serwerze i w turniejach. Na serwerze, gdy wybrany jest Standardowy, Dzikie talie są widoczne, ale szare, a podpowiedź mówi dlaczego.
- Karty mają trochę więcej głębi: ledwo widoczną fakturę papieru pod tekstem, lekki splot tkaniny na kolorowym tle, nazwę na wstędze rozwiniętej jak zwój oraz cieńsze, fazowane ramki wokół obrazka i samej karty. Teksty i liczby czyta się tak jak wcześniej, a mecz z kartami w ręce działa nawet nieco szybciej.
- Wszystkie ikony interfejsu mają teraz głębię i miękki cień. Gwiazdki rangi są wypukłe, a pusta gwiazdka wygląda jak wycięte gniazdo. Tryby gry (Graj i Arena, Zwykła i Rankingowa, Standardowy i Dziki) wybiera się ikonami z podpowiedziami, a wybrana ma złotą obwódkę.
- Karty, które co turę zmieniają się w ręce, już nie drżą, tylko powoli się kołyszą pod słabym tęczowym połyskiem. Z opcją „Mniej efektów” wszystko nowe na stole jest rysowane bez animacji.
- Tekst zaklęć i mocy bohatera pokazuje obrażenia i leczenie takie, jakie naprawdę będą, z Obrażeniami zaklęć i Prorokiem Velenem, między gwiazdkami jak w oryginale.
- Stronnik, któremu każesz zaatakować, zagrana karta i moc bohatera od razu przestają świecić, także w grze na serwerze. Stronnik ze Zrywem, który w tej turze może atakować tylko stronników, świeci nieco jaśniejszą zielenią.
- Talia stoi prosto w szczelinie i chudnie po każdej dobranej karcie. Okienka kart nie podają już dodatku.

### Naprawiono
- Kradzież życia i Święty ogień leczą w tej samej chwili, w której zadają obrażenia. Zmiennokształtność, Pazur i Ugryzienie dają atak i pancerz jednocześnie, a atak bohatera nie pojawia się już przed efektem.
- Postać zamrożona we własnej turze, gdy nie mogła już atakować, pozostaje zamrożona przez całą następną turę.
- Przycisk formatu w edytorze talii pokazuje format talii. Ikony u góry menu gry na serwerze nie nachodzą już na linię pod nimi, a jeśli w kompilacji brakuje WebRTC, pod „Gra przez kody” jest napisane dlaczego.

## [0.78.0] - 2026-12-03

### Dodano
- Nowe menu gry, krótsze i takie samo w każdej wersji: „Graj” (gra jednoosobowa: trening i samouczek; gra wieloosobowa: na serwerze, gra przez kody, turnieje), „Kolekcja”, „Tabela wyników”, „Powtórki”, „Ustawienia”, „Wyjdź z gry”. Menu, tryby, serwery, znajomi i filtry mają jeden wspólny zestaw rysowanych ikon, każda z podpowiedzią w języku gry.
- Każda wersja gry ma teraz samouczek, z tymi samymi kartami co w Klasyce. Wszędzie, gdzie wybierasz talię, także do turnieju albo gry towarzyskiej, jest przycisk „Kolekcja”: zbudujesz lub zaimportujesz talię i wrócisz. Zaproszenie od znajomego czeka, dopóki jesteś w kolekcji.
- Talię tworzy się teraz w formacie Standardowym albo Dzikim i zostaje przy nim. Dzika talia ma ramkę z pnączy i nie da się jej wybrać w grze Standardowej. Talia Standardowa staje się Dzika jednym przyciskiem, a z powrotem Standardowa tylko wtedy, gdy nie ma w niej Dzikich kart.
- Ekran wersji gry: gwiazdka oznacza ulubione wersje, każdy dodatek ma własne tło, a oś czasu u góry pokazuje wszystkie wersje. Wybierz dwie wersje i naciśnij „Pokaż różnice” albo przeglądaj sąsiednie pary w „Historii zmian”. Filtry zmian to pola do zaznaczania, z gotowym wyborem „Tylko zmiany w rozgrywce”.
- Każda wersja gry ma własną Arenę: przebieg w jednej wersji nie blokuje już Areny w innej. Przy wyborze kart widać te same podpowiedzi co w meczu, a wybrana karta wlatuje na listę talii.
- Turnieje należą do wersji gry i każdy ma tryb: Standardowy, Dziki albo Arena. W turnieju Areny nikt nie przynosi talii: gracze i boty składają swoje według zasad Areny przed pierwszą rundą. Boty dowolnego poziomu można dodawać, dopóki są wolne miejsca.
- Każdy gracz ma obrazek, jednego z 20 legendarnych bohaterów Klasyki (Leeroy, Ragnaros, Ysera i inni). Widać go wszędzie, gdzie pokazany jest gracz, a zmienić go można w panelu znajomych. W grze rankingowej obok imion obu graczy widać ich rangi.
- Pod twoim tagiem widać godło rangi, jej numer i prawdziwe gwiazdki, pełne i puste. Po grze rankingowej duży ekran pokazuje zdobytą lub utraconą gwiazdkę albo awans lub spadek rangi. Podczas szukania przeciwnika wokół bohatera kręci się złoty portal i przewijają się zmyślone zabawne imiona, aż bęben zatrzyma się na imieniu przeciwnika.
- Lista znajomych pokazuje, kto jest w sieci, a kiedy inni byli w niej ostatnio. Można też napisać do znajomego, który jest offline, a on przeczyta wiadomość, gdy się zaloguje.
- Nowe rewersy: sześć wspólnych (Palenisko, Runy, Smok, Gaj, Kuźnia, Przypływ) i po jednym dla każdego dodatku, każdy z jednym dużym wytłoczonym znakiem na spokojnym tle. W ustawieniach wskaż rewers kursorem, by zobaczyć go w dużym rozmiarze (na telefonie przytrzymaj na nim palec).
- Plansza meczu jest losowana spośród plansz epoki danej wersji i wszystkich wcześniejszych epok. Muzyka też, i nigdy ten sam utwór dwa razy z rzędu.
- Obrazek karty można osobno wykadrować dla jej wiersza na liście talii, a obrazek bohatera dla jego portretu. W Studiu jest do tego wybór okna.

### Zmieniono
- Ranking stał się „Tabelą wyników” z kartami „Rankingowa” i „Arena”, a pod „Rankingową” są „Standardowy” i „Dziki”. Nie ma już osobnej listy „Top 100 Legendy”: gracze Legendy są pierwsi na wspólnej liście, a kreska pokazuje, gdzie Legenda się kończy.
- W kolekcji strzałki stron są po bokach kart, a przewijanie idzie dalej od klasy do klasy aż do kart neutralnych. Typ, rzadkość i zestaw wybiera się z list, w których można zaznaczyć kilka pozycji.
- Ekran turnieju jest przebudowany: ikony na kartach, przyciskach i przy zasadach, czat po prawej w „Przeglądzie” i odliczanie do każdego etapu. W panelu administratora można ustawić, ile gier botów w turniejach toczy się naraz.
- Przyciski „Znajomi” i „Zgłoś problem” stoją razem w lewym dolnym rogu każdego ekranu, a w meczu nad nimi jest twoje imię. Przyciski ekranu serwerów, lobby i panelu znajomych są teraz ikonami.
- Dziennik zmian otwiera się na 10 najnowszych wersjach, a przyciski na dole przechodzą do starszych. W panelu administratora otwiera go numer wersji w rogu.
- Interfejs ma głębię. Przyciski i panele są oświetlone z góry, karty, stronnicy i talia rzucają miękkie cienie, nad planszą wisi ciepła lampa, a karta pod kursorem lekko się obraca i łapie odblask. Na słabszych urządzeniach wyłączy to „Mniej efektów” w ustawieniach.
- Talia stoi na krawędzi w szczelinie w stole i chudnie, gdy dobierasz, a dobrana karta wysuwa się ze szczeliny. Karta wtasowana do talii leci tam z miejsca, w którym była, a karty zniszczone w talii wychodzą z niej i płoną. Deck tracker pokazuje wtasowane karty, które znasz, z osobną sekcją dla talii przeciwnika.
- Zmieniona karta w ręce lekko się powiększa zamiast zostawiać zielony ślad, karty, które co turę zmieniają się w inne, mienią się, a kamienie zaklęć pokazują, ile brakuje do ulepszenia. Stronnik, który przyzywa kilku stronników, stawia ich po obu swoich stronach. Widzowie widzą obie ręce tam, gdzie leżą w meczu.

### Naprawiono
- Znak „Trujący” znów widać na stronnikach. „Koniec tury” obraca się tylko raz, gdy przeciwnik kończy turę, a znaki sekretów i zadań zostają nad nowym bohaterem.
- Muzyka nie milknie już po zwycięstwie lub porażce, w lobby ani w turniejach. Przełącznik Standardowy/Dziki w treningu zostaje na ekranie, przyciski Areny w grze przez kody nie zasłaniają już rogu ze znajomymi, a odłamki rozbitego bohatera pokazują portret taki, jaki był na stole.

## [0.77.1] - 2026-12-01

### Naprawiono
- W przeglądarce gry i pakiety mediów znów pobierają się z serwera. Wcześniej pobieranie dochodziło do końca, ale pakiet się nie instalował: „To nie jest pakiet gry” i „Pobrany plik jest uszkodzony”.
- Właśnie dodany serwer otwiera się od razu: „Otwórz” prowadzi do logowania. Wcześniej „Otwórz” nic nie robił, dopóki nie wyszło się z listy serwerów i nie wróciło.
- W panelu administratora obrazki i dźwięki gry stoją pod tą grą, z wcięciem. Jeśli serwer nie ma gry, taki pakiet jest pokazany osobno na dole, z ostrzeżeniem.
- Serwer nie przyjmie obrazków i dźwięków, dopóki nie ma ich gry, i mówi o tym wprost. Gry nie da się usunąć, dopóki są na serwerze obrazki i dźwięki dla niej: panel je wymienia i trzeba je usunąć najpierw.

## [0.77.0] - 2026-11-30

### Dodano
- Serwer ma teraz publiczny ranking dla każdej wersji gry: przycisk „Ranking” w menu wersji albo w lobby. Karta „Rankingowa” pokazuje miejsca, rangi i gwiazdki, numery Legendy i osobną listę „Top 100 Legendy”. Karta „Arena” pokazuje średnią liczbę zwycięstw, najlepszy przebieg, przebiegi z 12 zwycięstwami i liczbę przebiegów. Twoje miejsce jest na górze, twój wiersz jest podświetlony, lista przewija się po 50.
- Nazwę konta widzisz teraz tylko ty. W znajomych, czatach, meczach, turniejach, powtórkach i rankingu inni gracze widzą twój tag. Serwer nadaje go sam, a zmienić go możesz w panelu znajomych.
- Obrazki, dźwięki i muzyka gry mogą teraz przychodzić jako osobne pakiety mediów. Klasyka to sama gra (zasady każdej wersji, nasze dźwięki i muzyka) oraz pakiet mediów „Klasyka: obrazki i muzyka” (grafiki kart, tła i plansze każdego dodatku, wolna muzyka). Oba są w grze od razu.
- Pakiet mediów instaluje się z pliku albo z serwera. Jego obrazki, dźwięki i muzyka trafiają do wyboru gry w bibliotece gier i na liście gier serwera. Usuń go, a jego wygląd zniknie. Bez pakietów mediów gra sama rysuje karty. Serwer przyjmuje i rozdaje pakiety mediów tak jak gry i pokazuje każdy pod jego grą.

### Zmieniono
- Duże gry (Klasyka ze wszystkimi wersjami) nie zawieszają już przeglądarki: wcześniej przy pierwszym wejściu do Klasyki strona stała około 37 sekund. Wybór wersji, talie, szablony nowej talii i pierwsze sprawdzenie talii otwierają się teraz w ułamku sekundy zamiast w 2–6 sekund.
- Na komputerze i Androidzie zainstalowana gra jest raz rozpakowywana w tle (etap „Rozpakowywanie” w okienku instalacji, widocznym na każdym ekranie) i potem czytana z folderu. Plik gry zostaje. Gry zainstalowane wcześniej rozpakują się same przy pierwszym uruchomieniu nowego klienta. Serwer też raz rozpakowuje każdą grę obok swojego magazynu; pobiera się nadal plik gry.
- „Zgłoś problem” to teraz ikona obok przycisku Znajomi. Jest na każdym ekranie (menu, gra, oglądanie gry znajomego, powtórki), a przycisk Znajomi już jej nie zasłania. Liczba nieprzeczytanych odpowiedzi widać prosto na ikonie.

## [0.76.0] - 2026-11-28

### Zmieniono
- Gra ma teraz dwie gry: Klasyka (wszystkie wersje od 2014 do 2019 w jednym pakiecie) i Neon. Osobnych pakietów (Klasyka 2014, Naxxramas i dodatki) nie ma już w grze ani na serwerze; ich stare partie i talie zostają w bazie serwera.
- Klasyka otwiera ekran „Wersje”: wersje według epok, każda z datą i tym, co się zmieniło. „Graj w tej wersji” otwiera ją jak osobną grę z własnym menu, trybami, Areną, rankingiem i taliami; w środku nie da się przełączyć na inną wersję — „Opuść grę” wraca do listy. „Porównaj wersje” też jest tam, lokalnie i na serwerze.
- Każda wersja wygląda jak jej dodatek: menu, kolekcja, plansza i ekrany zwycięstwa, porażki i remisu. Każdy obrazek, dźwięk i czcionka leży w pakiecie jeden raz.
- Talie są osobne dla każdej wersji; twoje stare talie Klasyki (na urządzeniu i na serwerze) są raz kopiowane do wersji z maja 2014. Turniej tworzy się w jednej wersji i jednym trybie. Gracz może mieć na serwerze do 1000 talii zamiast 100.

## [0.75.0] - 2026-11-26

### Dodano
- ClassicHS Studio, edytor kart: osobna aplikacja na komputer i przeglądarkę. Zacznij własną grę albo otwórz kopię zainstalowanego pakietu: nazwy w 8 językach, zasady, obrazki, muzyka i dźwięki gry, klasy z bohaterami i mocami bohatera, zestawy, rzadkości, typy i gotowe talie. Grę można sprawdzić botami, zapisać jako .cardpack, zainstalować w grze, wysłać na serwer i wypróbować w meczu z botem. Zmiany zapisują się same.
- Karty w Studio: formularz z wartościami, typem, rzadkością, klasą (albo kilkoma), zestawem i słowami kluczowymi, nazwa i tekst w 8 językach z podświetleniem, obrazek z kadrowaniem, własne dźwięki i kwestie; karta i stronnik na stole widać od razu, tak jak rysuje je gra.
- Efekty z bloków „kiedy, na kogo, co zrobić”: Okrzyk bojowy, Ostatni Wydech, Combo, Sekrety, aury, początek i koniec tury, atak i obrażenia, 19 akcji (obrażenia, leczenie, dobieranie, przywołanie, wzmocnienia, Zamrożenie, Przemiana, Odkrycie i inne). Studio pisze skrypt Lua i podpowiada tekst karty; skrypt można poprawić ręcznie.

## [0.74.0] - 2026-11-26

### Dodano
- Podserwery: jeden serwer mieści wiele serwerów gry, każdy pod swoim adresem `/s/<nazwa>` z własnymi graczami, grami, rankingami, turniejami, czatami, powtórkami i ustawieniami. Jedno konto działa na wszystkich podserwerach. Zaproszenie administratora tworzy nowy podserwer; superadministrator ustala limit podserwerów i ograniczenia (gracze, pakiety, miejsce), administrator podserwera może je tylko obniżyć. Strona „Serwery” superadministratora: lista, zawieszenie, dostępność, wejście do panelu każdego podserwera, usunięcie. Wspólna biblioteka gier dla wszystkich podserwerów plus własne gry każdego z nich.
- Role i uprawnienia zamiast „administrator albo nie”: superadministrator, administrator, moderator, obserwator i własne role z uprawnień. Każda akcja administracyjna sprawdza swoje uprawnienie, strona „Role” je nadaje, dziennik pokazuje, kto co i kiedy zmienił.
- Zgłoszenia problemów z gry: przycisk z liczbą nieprzeczytanych odpowiedzi, zrzut ekranu (do 10 MB) i wiadomość głosowa (do 1 minuty), wysyłane przy następnym logowaniu bez sieci. „Moje zgłoszenia” to rozmowa z administratorem, otwarta lub zamknięta. Panel ma listę z nieprzeczytanymi, rozmowę z obrazkami i głosem, Rozwiązane, Odrzucone, łączenie duplikatów, usuwanie i czyszczenie starych, eksport jednego lub wielu do zip lub JSON i „Kopiuj dla agenta”.
- Czaty turniejowe: wspólny czat na liście turniejów i osobny dla każdego turnieju, oznaczenia „admin” i „twórca”, wiadomość usunięta przez moderatora zostaje jako „usunięte przez …”, czat turnieju zamyka się 10 minut po jego końcu. Panel pokazuje czaty i pisze w nich. Czaty i prywatne wiadomości są przechowywane 2 tygodnie; superadministrator ustala czas (albo bez limitu).

### Zmieniono
- Adres serwera w grze może mieć ścieżkę (`https://serwer/s/nazwa`).
- Trening pamięta tryb standardowy lub dziki; powtórki zachowują tryb; „Porównaj wersje” nie liczy już znaczników tekstu jako zmiany.
- Serwer liczy pamięć zestawów zasad (448 MB) zamiast ich liczby.

### Naprawiono
- Błogosławieństwo mądrości dobiera jedną kartę za każde błogosławieństwo, nie dwie. Siły natury nie da się zagrać przy pełnym stole. Mroźny Smutek przywraca stronnika swojego ostatniego ciosu. C'Thun przywrócony Odkupieniem lub Wskrzeszeniem dostaje wszystkie wzmocnienia kultystów.

## [0.73.0] - 2026-11-26

### Dodano
- Nowa gra „Hearthstone 2014–2019: wszystkie wersje”: jeden pakiet z wszystkimi 58 wersjami gry, od premiery w marcu 2014 do lipca 2019. Każda wersja ma swoje karty, moce bohatera i żetony, teksty tamtej łatki w 8 językach i swoje zasady: Spuszczenie psów za 2 na premierze, osłabienia Leeroya Jenkinsa, Dowódcy Pieśni Wojny, Yogg-Sarona i Ożywienia, dawna kolejność obrażeń Zamachnięcia, przywódcy murloków przed i po 6.2, Marin Lis i SN1P-SN4P dane przed swoimi dodatkami i wiele więcej.
- Wybór wersji w bibliotece gier: wersje pogrupowane według epok, każda z datą i tym, co się zmieniło. „Porównaj wersje” pokazuje każdą kartę, która różni się w dwóch dowolnych wersjach: po lewej jak w pierwszej, po prawej jak w drugiej, zmiany zakreślone na czerwono; dalej karty dodane i usunięte, z filtrami według klasy, zmiany i nazwy.
- Tryby standardowy i dziki od Szeptów Pradawnych Bogów: zestawy każdego trybu z ich czasu, gra standardowa tworzy tylko standardowe losowe karty, talie dzikie są oznaczone, edytor talii filtruje według trybu. Arena każdej wersji oferuje karty i zakazy swojego czasu. Każda wersja ma własne talie z HearthPwn — razem 2370.
- Gra na serwerze: ekran „Graj” wybiera wersję i tryb. Każda wersja i każdy tryb ma własny ranking i własnych przeciwników.
- Narzędzia debugowania znają każdą mechanikę: edytor sceny przyjmuje karty bohaterów, dowolną moc bohatera, zadania, słowa kluczowe i znaczniki z liczbą, wzmocnienia i Ostatni Wydech innej karty na dowolnej karcie. Każda karta ma scenariusze — ogólne i ponad sześćset trudnych interakcji ze wszystkich dodatków — ze znakami zaliczony / niezaliczony i przejściem przez całą grę karta po karcie; znaki eksportują się do JSON.
- Obrazek karty można przesunąć i powiększyć w jej okienku: art/<zestaw>/framing.json zestawu obrazków, stosowany wszędzie, gdzie widać obrazek.
- Gra rankingowa każdej wersji idzie według zasad swojego czasu: gwiazdki na rangę, bonus za serię zwycięstw, progi rang, reset sezonu (od 2018: 4 rangi poniżej najlepszej, nigdy poniżej 20 po osiągnięciu 15), rangi nowych graczy 50–26 od października 2018; nazwy rang takie, jakie miała gra. Arena zawsze trwa do 12 zwycięstw lub 3 porażek. Arena ich wersji dostaje 28 kart Tawern Czasu i 9 kart z BlizzConu, a od łatki 14.2 Zayle, Płaszcz Cienia, z jej pięcioma taliami.

### Zmieniono
- Gra z serwera, z pliku lub od przeciwnika przez kod instaluje się w tle i już nie zawiesza się na 99%: sprawdzenie pakietu 60 MB trwa ułamek sekundy zamiast 7–19 sekund. W tym czasie można opuścić ekran lub zagrać partię; małe okienko na każdym ekranie pokazuje etap. Przy wysyłaniu własnej gry na serwer i w panelu administratora widać etapy serwera.
- Telefony i składane telefony: każdy ekran widać w całości przy każdym rozmiarze i po każdym złożeniu, rozłożeniu lub obrocie; menu nie przewijają się już jak strona internetowa.
- Dopóki stół pokazuje jeszcze turę przeciwnika, twoja strona nic nie zdradza: żadnych podświetleń kart, przycisk dalej mówi „Tura przeciwnika”; wszystko zapala się naraz po animacjach.

### Naprawiono
- Historia meczu: magnetyczny stronnik, który się łączy, ma własną linię („… łączy się z …”) zamiast surowego słowa „fuse”.
- Tekst kart bez gotowego układu: linia złożona tylko ze słów kluczowych zostaje w osobnej linii, jak w grze (Zilliax nie stawia już „Magnetyzmu” w jednej linii z „Boską tarczą”).
- Osobne gry dostają poprawki znalezione przy budowie wersji: Działo okrętowe strzela po Okrzyku bojowym pirata, Cień nicości już się nie niszczy, Słowo mocy: Chwała leczy rzucającego, Sadzonka jest kartą druida, Zwoływacz mgieł wzmacnia też talię, Strzał snajperski widzi owcę z Mikstury przemiany, a Ciemność nie liczy się już dla Gigantów dżungli.

## [0.72.2] - 2026-11-20

### Zmieniono
- Nowe wersje wychodzą szybciej: kompilacja na GitHubie znów korzysta z pamięci podręcznej bibliotek Rust, testy gry działają w trakcie budowania wersji na macOS i Windows, tag wydania nie buduje już gry drugi raz, a serwer pobiera aktualizację prosto z GitHuba.

## [0.72.1] - 2026-11-20

### Dodano
- Panel administratora, Gry: paczki można zaznaczać (pojedynczo, całą listę albo wszystkie) i usuwać razem. Potwierdzenie wymienia, co zostanie usunięte; paczka, której nie udało się usunąć, zostaje zaznaczona, a komunikat podaje powód.

### Naprawiono
- Megazderzacz: po ciosie bohatera stronnik atakuje sąsiada, obrażenia idą w obie strony. Wcześniej ten atak nigdy nie następował. Zbiorowa histeria wykonuje teraz prawdziwy atak także na sojusznicze stronniki, więc efekty ataku i sekrety się uruchamiają.

## [0.72.0] - 2026-11-19

### Dodano
- Rozróba Rastakana 2018 (4 grudnia 2018): Rzeź za nadmiarowe obrażenia w twojej turze, loa i duch dla każdej klasy, Zul'jin ponownie rzuca każde zagrane zaklęcie, Spaczona krew Hakkara w obu taliach; cztery nowe karty klasyczne z listopada 2018 roku.
- Projekt Hukatomba 2018 (7 sierpnia 2018): stronnicy z Magnetyzmem łączący się z mechami, karty Omega na 10 kryształów many, Projekty dla obu graczy, Doktor Huk z nową mocą bohatera co turę, talie Świstomiga, bomby w talii przeciwnika.
- Rozkwit Cienia 2019 (9 kwietnia 2019): Dwuczary jeszcze raz wracają do ręki, Plany rosną co turę w ręce, Sługusy z małymi Okrzykami bojowymi, złoczyńcy Ligi Z.Ł.A.: Rafaam zamienia rękę i talię w legendarnych stronników, Hagata składa Grozę z dwóch zaklęć, Lazul odkrywa karty z ręki przeciwnika.
- Stół pokazuje, gdzie trafia efekt. Gdy karty w ręce dostają wzmocnienie, przez rękę przechodzi pas światła, a nad kartami wznoszą się strzałki. Efekt na talię sprawia, że talia pulsuje i nad nią rozbłyska pierścień. Nowa lub tańsza moc specjalna rozbłyska na swoim miejscu.
- Karta wtasowana do talii (twojej lub przeciwnika) leci do tej talii od tego, co ją tam wysłało: od zagranego zaklęcia, stronnika, bohatera, z ręki albo z drugiej talii. Karta dodana do ręki też leci ze swojego źródła: Włam bierze karty od bohatera przeciwnika, karta stworzona przez stronnika wylatuje ze stronnika. Karta, której nie możesz widzieć, leci rewersem do góry.
- Pojedynek: z każdej talii wylatuje karta, każda podpisana imieniem właściciela, obok duży koszt. Wygrana karta rozbłyska, przegrana ciemnieje, potem obie wracają do talii.
- Efekty na początek gry widać na stole. Karta Baku, Pożeraczki Księżyca, albo Genna Szarogrzywego wlatuje w moc specjalną, która rozbłyska, nowa lub tańsza. Z karty Księcia Malkezara do talii lecą pięć legendarnych stronników, a w historii jest o nim linijka.
- Zaklęcie z celem podczas celowania staje się wirem światła swojego żywiołu u początku strzałki. Wróci nad rękę, znów jest kartą. Przeciwnik nadal widzi tylko strzałkę od rewersu karty.
- Sekret, który się uruchamia, pokazuje się duży tuż nad swoim miejscem: rewers rośnie i odwraca się w kartę, z własnym dźwiękiem odkrycia sekretu.
- Przycisk Zakończ turę obraca się na drugą stronę, gdy tura przechodzi do przeciwnika i z powrotem.
- Historia ma linijki o wzmocnieniu ukrytych kart: „Kart w talii przeciwnika: 3, każda otrzymuje +1/+1”.
- Na telefonie trzymanym pionowo gra prosi o obrócenie go. W poziomie wszystkie ekrany poza samą partią zajmują całą szerokość, tekst jest na nich większy, a to, co nie mieści się na wysokość, przewija się palcem.

### Zmieniono
- Ikony ataku, zdrowia, pancerza i wytrzymałości siedzą w rogach karty i trochę wystają poza jej krawędź, a miecz ataku wskazuje na zewnątrz. Tekst ma około jednej piątej więcej miejsca. Teksty kart są dopasowywane od nowa: większe tam, gdzie się mieszczą, łamane między słowami, z ciaśniejszymi wierszami, gdy inaczej się nie da. Żaden tekst żadnej gry nie wychodzi już poza ramkę ani nie chowa się pod ikonami, w ręce, przy wymianie kart ani na dużej karcie. Klejnot rzadkości nie zasłania już nazwy, a liczba kopii w edytorze talii stoi na ciemnej plakietce.
- Duża karta pokazuje tylko własne powiązane karty: przy niezidentyfikowanym przedmiocie jego cztery wersje. Gdy jest ich więcej niż sześć, obracają się powoli jak koło widziane z boku. Karty trzech klas mają w prawym górnym rogu znak z ich klasami zamiast wiersza pod kartą. Kopię z Echa otacza szary płomień zamiast przyciemnienia, a jej tekst czyta się jak każdej innej karty. Pasywna moc bohatera, jak ta Hagathy, nie pokazuje już kosztu.
- Liczby kart w ręce są pokolorowane jak na stole: atak i zdrowie powyżej nadrukowanych na zielono, poniżej na czerwono, i rozbłyskują przy zmianie. Koszt mocy specjalnej jest zielony, gdy spadł, i czerwony, gdy wzrósł. Atak broni poniżej nadrukowanego jest teraz czerwony.
- Obrażenia i zamrożenie przychodzą w tej samej chwili: Pocisk lodu, Stożek zimna, Zamieć i cios Żywiołaka wody trafiają i zamrażają naraz.
- Nowe zamrożenie: kryształki lodu rozrastają się po portrecie od brzegu, szron okala krawędź, po lodzie przebiegają odblaski. Gdy stronnik albo bohater odmarza, lód topnieje.
- Trening ma trzy kroki: talia, przeciwnik, a potem poziom bota na liście od najłatwiejszego do najtrudniejszego, każdy poziom z obrazkiem swojej siły. Nowa talia zaczyna się od wyboru bohatera po portretach, w siatce trzy na trzy. Okno meczu turniejowego zwija się do przycisku u góry ekranu i znów się z niego otwiera. Nie zasłania już gry, ani wymiany kart, ani wyniku.
- Lunozwierz z dżungli znów jest Bestią w grach od „Ligi Odkrywców” do „Wiedźmiego Lasu”, jak w Hearthstone do aktualizacji 11.4 (2018). Nie miał typu, więc karty szukające Bestii go nie liczyły.

### Naprawiono
- Gra na serwerze (rankingowa, zwykła, Arena, z botem) nie zamiera już po wyborze, który nie zmienia niczego na widoku. Tak było z Adaptacją Agresywnego pisklęcia po jego ataku: po wybraniu Prowokacji, Furii wichru albo Boskiej tarczy gracz nie mógł nic zrobić, dopóki zegar nie zakończył tury.
- Na ekranie „Gry” prawy panel z opisem gry się przewija, a przyciski „Graj w tę grę” i „Usuń” stoją pod nim i zawsze są widoczne. Przy długim opisie wychodziły poza dolną krawędź okna, także na telefonie.
- Muzyka legendarnego stronnika przy zagraniu idzie teraz z głośnością efektów dźwiękowych, a nie muzyki. Przy ściszonej muzyce ledwo było ją słychać pod dźwiękami karty, a przy wyłączonej nie grała wcale.
- Muzyka legendarnego stronnika znów gra, gdy zostaje on zagrany w grze z własnymi oryginalnymi dźwiękami. Dopóki zestaw dźwięków nie był wybrany ręcznie, grał zestaw wygenerowany: kwestie kart było słychać, ale muzyki legendarnych stronników i własnych dźwięków kart już nie. Teraz gra oryginalny zestaw dźwięków danej gry, dopóki nie wybierzesz innego.
- Ekrany poza partią są porządniejsze. W bibliotece gier każda gra ma własny kafelek z obrazkiem i nazwą, a pod nim pełną nazwę z rokiem i rozmiar pliku w języku interfejsu; błąd po dodaniu pliku widać w całości. Komunikaty zawijają się na kilka wierszy, zamyka je krzyżyk i pokazują się także bez logowania na serwer. Panel znajomych, czat i okna serwera nie prześwitują już przez ekran pod spodem, a zapisany tag od razu pojawia się w panelu. Błędy logowania, wyniki sprawdzania pakietu i zły adres serwera są wyjaśnione w języku interfejsu. W powtórkach długie nazwy kończą się wielokropkiem, a „Oglądaj” jest wyłączone dla gry, której nie ma na urządzeniu, i podpowiedź mówi, czego brakuje.
- Tytuły gier są teraz pisane krojem Alegreya SC. W starym kroju 1 wyglądała jak I, a „OO” zlewało się w pierścienie; nowy ma cyrylicę, więc rosyjskie tytuły wyglądają jak angielskie.
- Gra w przeglądarce nie zajmuje już coraz więcej pamięci z każdą partią. Każdy odtworzony utwór muzyczny zostawał na zawsze w pamięci strony, około 30 MB na partię, i po kilku godzinach turnieju przeglądarka zwalniała. Poza tym lista turniejów nie rysuje już od nowa każdego wiersza w każdej klatce, a strona turnieju, gdy grają w nim boty, odświeża się najwyżej raz na sekundę.
- Długie nazwy nie są już ucinane i nie wchodzą na sąsiedni tekst. Imię bohatera na liście talii, imię przeciwnika na Arenie i nazwa gry w nagłówku lobby powoli przesuwają się tam i z powrotem, opis gotowej talii łamie się na wiersze, a kod talii w oknie eksportu widać w całości. Okna talii mają własne tło, a błąd importu zostaje w swoim oknie. Karty do wyboru na Arenie nie zasłaniają już wiersza z zasadami, wynik ostatniej gry rankingowej nie zostaje już na ekranach Areny, przełącznik „Pełny ekran” dobrze widać także wyłączony, wskazówkę samouczka da się przeczytać także na jasnym stole, a nazwa gry na stronie turnieju jest przetłumaczona.
- Stół meczu jest bardziej uporządkowany. Zadanie i sekrety stoją półkolem nad portretem bohatera, a licznik zadania nie leży już na ramce. Licznik many ma własne tło przed ręką, więc ostatnia karta nie zasłania już cyfr. „Poddać mecz?” otwiera się we własnym oknie, przez obraz wyniku nie prześwituje już stół, przycisk „Tura przeciwnika” nie wychodzi poza okno, a odliczanie przy wymianie kart jest większe. Drugie kliknięcie prawym przyciskiem lub dotknięcie zamyka emotki. Karta z więcej niż sześcioma podpowiedziami przewija je powoli w kółko, od dołu do góry. Długie imiona w oknie tury z historii przechodzą do drugiej linii.
- Oglądanie i powtórki. Zegar meczu pokazuje widzowi czas od początku gry, a nie 0:00. Zamiast paska „Widz” pod przyciskiem znajomych jest oko: naciśnij je, by zobaczyć, kto z kim gra. Zwinięty czat podczas meczu jest wąski i stoi obok imienia gracza, nie zasłania ręki. W odtwarzaczu powtórek dolny pasek mieści turę, imiona i wynik, a imię gracza obok stołu łamie się na słowa. Nowe imię na serwerze i w profilu ma teraz najwyżej 16 znaków; dłuższe starsze imiona są pokazywane z „…”.

## [0.71.1] - 2026-11-13

### Naprawiono
- Partia nie zamarza już na pół minuty w dużych grach, na przykład w Wiedźmim Lesie, gdy karta pierwszy raz zadaje obrażenia lub leczy (tak było z Koboldem bibliotekarzem, który rani własnego bohatera) albo gdy trzeba narysować kartę bez obrazka. Gra planowała wtedy rysunki wszystkich kart naraz; teraz trwa to chwilę.

## [0.71.0] - 2026-11-12

### Dodano
- Licznik klatek na sekundę: przełącznik „Licznik FPS” w ustawieniach (domyślnie wyłączony) pokazuje je małym drukiem w lewym górnym rogu każdego ekranu.
- Dźwięk Opus: wszystkie dźwięki, kwestie i muzyka pakietów są teraz w Opus, a gra odtwarza je na każdej platformie, także w przeglądarce. Wyższa jakość: głos 48 kb/s, dźwięki 96 kb/s, muzyka 128 kb/s.
- Pakiety mogą dawać kartom dźwięki według roli: celowanie (gra, gdy wybiera się cel), pocisk, trafienie, aktywacja, ujawnienie sekretu, postęp zadania, złamanie broni; muzyka wymiany kart, zwycięstwa i porażki. Karta bez własnego dźwięku gra wspólny.

### Naprawiono
- Muzyka menu znów jest w zbudowanej grze: brakowało jej w wydaniach.
- Moc bohatera, ujawnienie sekretu, postęp zadania i początek tury znów słychać w meczu; dźwięk „Twoja tura” gra tylko w twojej turze.

## [0.70.0] - 2026-11-12

### Dodano
- **Jedenaście nowych gier, dodatki po Naxxramas.** Każda ma wszystkie karty gier przed nią (Podstawowe, Klasyczne, Naxxramas i kolejne po kolei), a każda karta jest taka, jaka była w dniu premiery dodatku: koszt, statystyki, rasa, teksty w 8 językach. Każda gra ma własne szablony talii mety z tamtego czasu (od 10 do 19), boty, które w nią grają, własny wygląd i symbol dodatku.
- Gobliny kontra gnomy 2014 (karty z 8 grudnia 2014): Mechy, części zamienne, Mega-Furia Wichru, Głowa Mimirona.
- Czarna Góra 2015 (2 kwietnia 2015): Smoki i karty „jeśli masz w ręce Smoka”, Imperator Thaurissan, Nefarian.
- Wielki Turniej 2015 (24 sierpnia 2015): Inspiracja, Pojedynki, ulepszone Moce Bohatera.
- Liga Odkrywców 2015 (12 listopada 2015): Odkrycie, Reno Jackson, Brann Miedziobrody.
- Szepty Pradawnych Bogów 2016 (26 kwietnia 2016): C'Thun i jego rytuały, N'Zoth, Yogg-Saron oraz dwanaście zmian kart Klasycznych z tego dnia.
- Noc w Karazhanie 2016 (11 sierpnia 2016, pierwsze skrzydło): portale, Strażnik Medivh i Atiesz, Książę Malkezar, Barnes.
- Ciemne zaułki Gadżetonu 2016 (1 grudnia 2016): Jadeitowe Golemy, Kozakus, karty trzech klas naraz.
- Podróż do Un'Goro 2017 (6 kwietnia 2017): Zadania i ich nagrody, Adaptacja, Żywiołaki, uśpieni stronnicy.
- Rycerze Mroźnego Tronu 2017 (10 sierpnia 2017): karty bohaterów Rycerzy Śmierci, Kradzież życia, Zombiebestia z dwóch Bestii.
- Koboldy i katakumby 2017 (7 grudnia 2017): stronnicy prosto z talii na stół, rosnące Kamienie Zaklęć, legendarna broń.
- Wiedźmi Las 2018 (12 kwietnia 2018): Echo, Zryw, karty do talii tylko o parzystych albo tylko o nieparzystych kosztach (Genn i Baku).
- Nowych gier nie ma w kompilacjach klienta, więc aplikacje na komputer, Androida i przeglądarkę nie urosły. Grę można pobrać z serwera albo zainstalować plik ClassicHS-x.y.z-<gra>.cardpack ze strony wydania. Każda gra jest samodzielna i nie potrzebuje innych: ma przy sobie obrazki starszych kart, a nowe karty mają proste rysowane obrazki.
- Karty w ręce, których warunek jest teraz spełniony, świecą na żółto: Kombinacja, „jeśli w twojej talii nie ma duplikatów”, „jeśli masz w ręce Smoka” i inne.
- Karty dodatków pokazują symbol dodatku, także obok dużej karty; kolekcja ma filtr dodatków.
- Stół i historia meczu pokazują nowe mechaniki: Pojedynek z kartą z każdej talii, postęp Zadania obok bohatera, uśpionych stronników, dodatkową turę, karty bohaterów z ich Pancerzem, Kradzież życia, karty kilku klas.
- We własnym lokalnym pakiecie z dźwiękami legendarne karty mają swoją muzykę: gra, gdy karta zostaje zagrana, a muzyka w tle w tym czasie cichnie.

### Zmieniono
- Lont tury pali się w stronę przycisku Koniec tury, jak w Hearthstone.
- Każda strona ma najwyżej 5 Sekretów, jak w Hearthstone od 2014 roku. Szóstego Sekretu nie da się zagrać z ręki, Szalony naukowiec przy pięciu zostawia Sekret w talii, a Mistyczka z Kezanu niszczy Sekret zamiast go przejąć.
- Pakiet może ważyć do 1 GiB (2 GiB po rozpakowaniu), w kliencie i na serwerze, także pakiet gracza. Serwer czyta pakiet z dysku po kawałku i nigdy nie trzyma go w pamięci w całości.
- Serwer instaluje dołączone gry w tle: po aktualizacji od razu przyjmuje graczy, a nowa gra pojawia się na liście, gdy tylko przejdzie sprawdzenie.

### Naprawiono
- Bot, który nie może wykonać ruchu (na przykład po błędzie w skrypcie karty), nie powtarza go już bez końca: zatrzymuje się z jednym błędem.
- Niemiecki tekst ulepszonej Mocy Bohatera Paladyna w Classic nie pokazuje już pustych nawiasów.

## [0.67.0] - 2026-11-11

### Dodano
- Boty w turniejach: twórca dodaje boty wybranego poziomu (Łatwy, Średni, Trudny, Bardzo trudny — po dwa na serwerze) do limitu graczy i może je usunąć. Boty przynoszą talie gry, przyjmują mecze, banują, wybierają talię i rozgrywają każdą grę do końca; ich mecze idą jednocześnie. Twórca zawsze może oglądać mecze turnieju; powtórki są zapisywane. Bot zajęty w innym turnieju jest wolny dopiero po jego końcu.

## [0.66.0] - 2026-11-10

### Dodano
- Panel administracyjny, strona gracza: dla każdej gry — ranga (ranga, gwiazdki, Legenda, seria, ukryte MMR; powrót do początku sezonu), ustawienia gry, talie (karty, kopiowanie kodu, dodanie z kodu sprawdzonego regułami, zmiana nazwy, usunięcie, kopiowanie innemu graczowi); przebieg Areny (wygrane, przegrane, reset, zakończenie); tag. Zmiany od razu docierają do gracza, jeśli jest online, i trafiają do dziennika. Kod talii (format Hearthstone) można skopiować wszędzie, gdzie panel pokazuje talie: w statystykach, na stronie meczu, u uczestników turnieju.

## [0.65.0] - 2026-11-10

### Dodano
- Bardzo trudny na serwerze: boty admina mogą grać na tym poziomie, a Legenda w rankingu, która długo czeka na przeciwnika, dostaje bota automatycznego Bardzo trudnego zamiast Trudnego (3 sekundy na decyzję na serwerze).

## [0.64.0] - 2026-11-10

### Zmieniono
- Bardzo trudny bot na treningu jest silniejszy: szuka planu na całą turę (przeszukiwanie wiązkowe), patrzy na odpowiedź przeciwnika i własną następną turę, a pozycje ocenia modelem wyuczonym na 2000 gier. Wygrywa 60% gier z Trudnym (400 gier na 19 taliach) i 72% ze Średnim. Jak dotąd myśli do 6 sekund na decyzję i kończy 10 sekund przed końcem swojej tury.

## [0.63.0] - 2026-11-10

### Dodano
- Panel administracyjny, statystyki: macierz klasa przeciw klasie (skuteczność wiersza przeciw kolumnie, liczba gier, od czerwieni do zieleni, lustra na przekątnej, suma każdej klasy); wybór wcześniejszych okresów — wczoraj, dowolny miniony dzień, tydzień, miesiąc, rok. Dzienne statystyki talii i kart są trzymane 400 dni; statystyki zajmują prawie o połowę mniej miejsca.

## [0.62.0] - 2026-11-10

### Dodano
- Panel administracyjny: wersja serwera w rogu każdej strony; pulpit pokazuje, ile miejsca zajmują baza danych i magazyn pakietów.
- Panel administracyjny: powtórka każdej gry wprost na jej stronie — Play otwiera ją na dole jak w kliencie (okrojona wersja webowa tylko z odtwarzaczem powtórek; pakiet gry pobiera z serwera). Zamyka się krzyżykiem albo przy zmianie strony.
- Panel administracyjny: statystyki w stylu HSReplay dla każdej gry — skuteczność klas według trybu i rangi, 20 najlepszych talii i 5 najlepszych każdej klasy, karty (w ilu taliach, kopie, skuteczność talii, jak często zagrywane i skuteczność po zagraniu, mulligan: zostawiona czy wymieniona), za tę godzinę, dzień, tydzień, miesiąc, rok i cały czas, z wykresami i angielskimi nazwami kart. Aktualizowane po każdej grze; wcześniejsze gry pochodzą z ich powtórek.

## [0.61.0] - 2026-11-10

### Dodano
- Boty serwera grają we wszystkie gry na serwerze, nie tylko w Klasykę: w każdą dołączoną lub wysłaną grę. Gdy w czasie ustawionym w panelu administracyjnym nie znajdzie się przeciwnik, przychodzi bot z talią z szablonów tej gry (albo talią startową klasy) i gra jej kartami.
- Na trening wraca bot Bardzo trudny — pierwszy trudny bot: waży każdą akcję w nawet 200 przypuszczeniach co do ukrytych kart i całą turę przeciwnika. Myśli, dopóki z jego tury zostało ponad 10 sekund, potem bierze najlepsze, co znalazł, i szybko kończy turę, więc nigdy się nie zawiesza i nie traci tury.

## [0.60.0] - 2026-11-10

### Dodano
- **Nowa gra, Naxxramas 2014**: wszystkie karty Podstawowe i Klasyczne oraz 30 kart Klątwy Naxxramas z ich żetonami, każda jak w dniu premiery przygody (22 lipca 2014): Grabarz +1/+1, Szlamobekacz 3/5, Reinkarnacja za 2, bez rasy Nieumarły, Łuk z Orlego Rogu rośnie tylko od twoich Sekretów (łatka 1.1.0.6024).
- Nowe mechaniki w silniku: podwójne Agonie (Baron Rivendare), Trucizna (Maexxna), stronnicy polegli w tej turze wracają (Kel'Thuzad), zaklęcia przeciwnika kosztują więcej (Loatheb), Feugen i Stalagg, Szalony Naukowiec, Zatrute Nasiona, Reinkarnacja i inne.
- 10 szablonów talii mety z 2014, boty, które grają w Naxxramas, własny wygląd (menu, stół, ekrany wyników) i uproszczone grafiki 2D dla nowych kart; instaluje się jak zwykły pakiet i jest na serwerze.

## [0.51.0] - 2026-11-10

### Zmieniono
- Karty Klasyczne i Podstawowe są jak w czerwcu 2014 (ostatnia łatka przed Naxxramas), według ówczesnych danych gry i historii w Hearthstone Wiki: Przywódca Defiasów 2/2; Zguba Zagłady zadaje 2 i przyzywa jednego z sześciu demonów z 2014; Łuk z Orlego Rogu rośnie od każdego ujawnionego Sekretu; Roześmiana Siostra kosztuje 3; wraca Sukkub (nie Spaczony Tropiciel); Cień Niczego znika na koniec tury; Mechy i Nieumarli z 2014 nie mają rasy; 37 tekstów i ponad 40 nazw jak w 2014 we wszystkich językach.
- Nozdormu działa: dopóki jest na stole, tura trwa 15 sekund — na serwerze, na treningu z botem i w grze przez kod (z lontem).

### Dodano
- Oryginalne głosy kart i bohaterów w twoim lokalnym pakiecie: dźwięk i kwestia stronnika, gdy wchodzi, atakuje i ginie, dźwięki zaklęć, emotki i kwestie bohaterów (za mało many, nie może atakować, początek gry). Pakiet buduje się lokalnie (tools/fetch_original_sounds.py, pack.py --sound-set i --voice) i nigdzie nie jest wysyłany.
- W twoim lokalnym pakiecie grafik: grafiki z 2014 kart, których grafika później się zmieniła (Sukkub, Harpia Wichrogniewu, Strażniczka Sekretów, Wypatroszenie, Ugryzienie, Śmiertelny Strzał, Rozłupanie Czaszki).

### Naprawiono
- Efekty w trakcie ataku dzieją się w połowie drogi: atak staje, Sekret się ujawnia i działa w pełni (Szlachetne Poświęcenie — atak trafia w Obrońcę, Zmylenie — w nowy cel, Lodowa Pułapka — atakujący wraca do ręki, Wyparowanie — atakujący ginie w locie, Wybuchowa Pułapka), a leczenie Czempionki z Prawdziwego Srebra też w połowie drogi.
- Boska Tarcza pęka w tej samej chwili, w której atakujący otrzymuje obrażenia.
- Wytrzymałość broni poniżej tej z karty jest czerwona, jak zranione zdrowie.
- Obrażenia od zaklęć na stronniku mają nowy magiczny efekt; śpiący stronnik wypuszcza zielone z; ukryte efekty (Zepsucie i inne) są oznaczone na stronniku i opisane na jego dużej karcie.
- Odrzucone karty wylatują w górę i płoną; karta skopiowana z ręki przeciwnika przylatuje z tej ręki.
- Pakiet gracza na serwerze może ważyć do 128 MiB (jak w kliencie).

## [0.50.0] - 2026-11-09

### Dodano
- **Turnieje** na serwerze: każdy tworzy turniej w menu gry „Turnieje”. Formaty: pucharowy (jedno lub dwa życia, z drabinką przegranych), system szwajcarski, każdy z każdym, drużynowy (Scheveningen). Serie Conquest lub Last Hero Standing, od Bo1 do Bo7, z banami lub bez. Zapisy, talie różnych klas, drabinka, miejsca z medalami dla pierwszej trójki, zakładki Nadchodzące, Zakończone, Zamknięte. Minuta na każdy krok meczu (przyjęcie gry, ban, wybór talii).
- **Powtórki**: każda gra na serwerze jest zapisywana; ostatnie 10 gier jest w menu gry „Powtórki”. Ogląda się je z przewijaniem po turach i akcjach, obie ręce odkryte. Eksport i import pliku powtórki.
- **Oglądanie** gry znajomego: „Oglądaj” na liście znajomych. W turniejach twórca i wyeliminowani gracze mogą oglądać mecze z odkrytymi rękami, jeśli twórca na to pozwala.
- **Rejestracja z kluczem zaproszenia**: admin włącza ją w panelu administracyjnym, tworzy klucze (notatka, liczba użyć) i widzi, kto przyszedł z jakim kluczem.
- W panelu administracyjnym: czas, po którym zamiast żywego przeciwnika przychodzi bot (od 0 do 10 minut), strony kluczy zaproszeń i turniejów, pobieranie powtórki gry.
- Paralaksa w menu głównym: obraz, cząsteczki i pył przesuwają się za myszą lub przechyleniem telefonu.

## [0.42.2] - 2026-11-05

### Zmieniono
- Ekran dotykowy: z małej ręki nie da się już od razu wyciągnąć karty. Pierwsze dotknięcie tylko otwiera rękę (jak w 0.42.0).

## [0.42.1] - 2026-11-05

### Naprawiono
- Szukanie gry na serwerze z talią zapisaną na serwerze nigdy się nie kończyło: serwer odrzucał talię z powodu pola z notatkami. Teraz klient go nie wysyła, serwer przyjmuje takie talie, a odmowa kończy szukanie.
- Gry na serwerze (Arena, rankingowe, zwykłe) zawieszały się, gdy stronnik wchodził na stół: numery z odpowiedzi serwera nie zgadzały się z numerami na stole.
- Pełna talia nie zasłania już zegara gry: stos rośnie w dół.
- Stronnik puszczony na stół podczas animacji od razu staje na swoim miejscu i tam czeka, zamiast wracać do ręki.
- Ekran dotykowy: kartę można od razu wyciągnąć z małej ręki, bez osobnego dotknięcia, by ją otworzyć.

## [0.42.0] - 2026-11-03

### Dodano
- Ekran dotykowy (Android i przeglądarki): ręka czeka mała w prawym dolnym rogu; dotknięcie ją otwiera, dotknięcie obok zamyka.
- Ekran dotykowy: dotknięcie karty w ręce tylko ją pokazuje. Karta zostaje zagrana tylko, gdy przeciągniesz ją ponad dolną jedną trzecią ekranu; puszczona niżej wraca do ręki.
- Ekran dotykowy: wszystkie listy (talie, kolekcja, gry, serwer, znajomi, czat, historia i inne) przewijają się palcem, także gdy ruch zaczyna się na przycisku; szybkie przesunięcie przewija dalej siłą rozpędu.
- Ekran dotykowy: długie przytrzymanie pokazuje podpowiedź (karty w talii, twojej i przeciwnika; dlaczego talii nie można zagrać; co robią przyciski) i działa jak prawy przycisk (emotki twojego bohatera).
- Ekran dotykowy: w kolekcji i w drafcie Areny dotknięcie dodaje kartę; długie przytrzymanie tylko ją pokazuje.

### Zmieniono
- Talia na stole jest wyraźnie grubsza, gdy ma dużo kart, i cieńsza, gdy ma mało.

### Naprawiono
- Stronnik, którego kładziesz, stoi w wybranym miejscu, gdy działa jego Okrzyk bojowy, i potem się nie rusza (wcześniej na chwilę wracał do ręki i przylatywał z powrotem).

## [0.41.1] - 2026-11-03

### Naprawiono
- „Wyślij grę” na serwer proponuje teraz także twoją własną wersję gry, którą serwer już ma (te same zasady, własne obrazki): na przykład Classic z twoim zestawem grafik.

## [0.41.0] - 2026-11-03

### Dodano
- Samouczek do Neonfall: sześć misji z bossami, od pierwszej karty do wszystkich mechanik gry, w ośmiu językach.
- Dodawanie gry z pliku pokazuje, co się dzieje: czytanie pliku z paskiem postępu, potem sprawdzanie.

### Naprawiono
- W paczce Classic nie było widać rosyjskich liter: jej czcionka tytułów nie ma cyrylicy. Brakujące litery biorą się teraz z czcionki klienta, a tytuł w menu gry jest pisany wielkimi literami.
- Stronnik z Okrzykiem bojowym najpierw ląduje na stole (pozostali robią mu miejsce), potem działa Okrzyk, potem stronnik się ustawia.
- Karta dobrana przez inną kartę (Początkujący inżynier) przylatuje z talii, a nie od stronnika.
- Własny zestaw grafik zaimportowanej paczki (zbudowany z folderu twórcy) można teraz wybrać.

## [0.40.0] - 2026-11-03

### Zmieniono
- Gra nazywa się **Classic Heroes Showdown** (w skrócie Classic HS). To teraz silnik gier karcianych: każda gra to paczka z własnymi zasadami, kartami, wyglądem, muzyką, samouczkiem i szablonami talii.
- Nowe menu: Graj, Ustawienia, Wyjście. Graj → Bezpośrednio (biblioteka gier, potem menu wybranej gry w jej stylu) lub Serwer (połączenia, logowanie, strona serwera ze znajomymi i grami serwera).
- Ustawienia ogólne: język, głośność, rewers kart, szybkość animacji, drżenie ekranu, pełny ekran. Zestawy grafik i muzyki wybiera się dla każdej gry (w trybie serwera zapisywane na serwerze); narzędzia debugowania są w ustawieniach wewnątrz gry.
- Talie są przypisane do gry; na serwerze to talie serwera dla tej gry, a lokalne można tam skopiować. Na liście nie ma już gotowych talii: nowa talia zaczyna się od zera albo od szablonu z paczki.
- Samouczek i efekty sceny (deszcz, śnieg, iskry) są teraz częścią paczki. Wygląd karczmy przeniósł się do paczki Classic; sam klient wygląda neutralnie.

### Dodano
- Narzędzia paczek w bibliotece gier: zbudować grę z folderu, sprawdzić ją (pliki, JSON, skrypty Lua z numerem wiersza, grafiki, tłumaczenia, samouczek), rozegrać próbne partie botów, zainstalować.
- Strona ma dział „Dla twórców”: własna gra, skrypty kart w Lua, opis API silnika, sprawdzanie i testy, interaktywna mapa architektury. Strona główna jest w stylu Neonfall.
- Przy aktualizacji ustawienia przenoszą się same: zestawy grafik i muzyki do Classic, serwery do połączeń, twoje talie do ich gry.

## [0.32.0] - 2026-11-02

### Dodano
- Talie można trzymać na serwerze gry: znak chmury przy talii. Talia zapisuje się przy każdej zmianie i pojawia się na innych urządzeniach po zalogowaniu.
- Nowy zestaw obrazów „Prosty 2D” dla Neonfall.
- Telefony: długie przytrzymanie pola tekstowego otwiera menu (Wklej, Zaznacz wszystko, Kopiuj, Wytnij); przy haśle logowania jest przycisk Wklej.

### Naprawiono
- Ruchy są widoczne po kolei i krok po kroku: karta przeciwnika wylatuje z ręki, strzałka pokazuje cel, a każdy efekt widać osobno (Tajemne pociski i Szalony bombowiec trafiają po jednym). Działa to w obie strony i przy szybkiej animacji.
- Mulligan: wymienione karty wracają do talii, nowe stają na ich miejscach, potem pojawia się Moneta, a karty trafiają do ręki w tej samej kolejności.
- Android: nie dało się wkleić skopiowanego hasła w pole logowania.
- Podczas szukania gry na serwerze działa tylko Anuluj: inne tryby, arena, wylogowanie i zmiana gry czekają, aż wyszukiwanie zostanie anulowane.
- Wersja przeglądarkowa nie ładuje już starej wersji z pamięci podręcznej: nowa wersja wczytuje się przy zwykłym odświeżeniu.

## [0.31.0] - 2026-10-30

### Dodano
- Trening z mądrym botem na wybranym poziomie: łatwy, średni lub trudny. To ten sam bot co na serwerze; widzi tylko swoje karty. Działa na wszystkich platformach i bez internetu; bot myśli w tle, a gra się nie zacina.
- Serwer: gracz, który czeka sam 30 sekund w kolejce rankingowej, zwykłej lub areny, dostaje autobota na jedną grę. Jego siła zależy od ukrytego rankingu gracza, na arenie — od zwycięstw w serii.
- Boty na arenie biorą losowego bohatera z trzech; łatwy bot wybiera karty losowo, średni zwykle najlepsze, trudny zawsze najlepsze pod krzywą many.
- Po najechaniu na kartę widać karty, które tworzy lub przywołuje (żetony, przemiany, karty Wybierz jedno, moc bohatera).
- Edytor talii pokazuje krzywą many nad listą kart.

### Naprawiono
- Boty serwera nie zawieszają się już na minuty przy pełnym stole i nie przegrywają przez spóźnione ruchy. Ruch, który przyjdzie po końcu tury, serwer odrzuca bez kary — to chroni też graczy z wolnym łączem.
- Silnik zasad jest szybszy: kopia partii około 10 razy, ruch 3,5 razy.

## [0.30.0] - 2026-10-26

### Dodano
- Gra przez kody (bezpośrednio, bez serwera) działa teraz nie tylko w przeglądarce, ale też na Windows, macOS, Linux i Android. Także między różnymi platformami, na przykład przeglądarka przeciw Androidowi.

### Naprawiono
- Firefox: Ctrl+V i Cmd+V nie wklejały tekstu do pól, a kliknięcie pola otwierało menu „Wklej”. Wklejanie działa, a menu już się nie pojawia.

## [0.29.2] - 2026-10-25

### Naprawiono
- Android: aplikacja nie mogła połączyć się z serwerem gry — logowanie, rejestracja, gra online, pobieranie gier. W kompilacji brakowało uprawnienia do internetu; teraz jest, a kompilacja to sprawdza.

## [0.29.1] - 2026-10-24

### Dodano
- Panel serwera: własna ikona karty — złoty kafelek z ciemnym rombem z logo.

## [0.29.0] - 2026-10-24

### Dodano
- Boty na serwerze: serwer uruchamia własnych graczy Classic — w grach rankingowych, zwykłych i na Arenie — żeby zawsze było z kim zagrać. Panel administracyjny serwera ma nową stronę „Bots”: liczba, siła (łatwe, średnie, silne), tryby, harmonogram i przerwy; włączanie i wyłączanie na żywo; co robi każdy z nich, jego gra jego oczami, ostatnia decyzja i dziennik.
- Boty grają uczciwie: jak każdy gracz, tym samym protokołem, i widzą tylko swoją stronę; ukryte karty przeciwnika oceniają według prawdopodobieństwa.

## [0.28.4] - 2026-10-24

### Dodano
- Nowy zestaw obrazów dla Classic, „Fotorealistyczny”: wszystkie 534 karty w stylu fotorealistycznym z bardzo małą liczbą szczegółów. Wybór: Gry → Classic 2014 → Obrazy kart (albo w ustawieniach).

### Naprawiono
- Android: gra nie zawiesza się już na ekranie startowym. Kompilacja kompresowała wbudowane gry (paczki) w APK i Android czytał je minutami; teraz są zapisane bez kompresji, a gra otwiera się w kilka sekund.
- Przeglądarka: Ctrl+V (Cmd+V) w polu tekstowym wkleja to, co jest teraz w schowku. Wcześniej pierwsze wklejenie dawało poprzednią zawartość (albo nic), np. hasło skopiowane z menedżera haseł.
- Android: pole hasła jest oznaczone jako hasło, więc klawiatura i menedżer haseł mogą podsunąć zapisane hasło; adres serwera ma klawiaturę do adresów.
- Telefony: pole tekstowe unosi się nad klawiaturę ekranową; wcześniej klawiatura zasłaniała pola na dole ekranu i nie było widać wpisywanego tekstu. Podpowiedź na liście serwerów nie wchodzi już pod przycisk „Zamknij”.

## [0.28.3] - 2026-10-24

### Naprawiono
- Android: biblioteka zasad gry jest zbudowana dla stron pamięci 16 KB (telefony z Androidem 15 i nowszym). Takie telefony uruchamiały grę w trybie zgodności albo wcale.
- Nie ma już domyślnego serwera: gra uruchamia się i działa bez serwera; serwer dodasz później w Ustawienia → Serwery gry (albo przyciskiem serwera w Grze sieciowej).

## [0.28.2] - 2026-10-23

### Dodano
- Nowy zestaw obrazów dla Classic, „Prosty malowany”: wszystkie 534 karty jako malowane ilustracje z bardzo małą liczbą szczegółów. Wybór: Gry → Classic 2014 → Obrazy kart (albo w ustawieniach).

## [0.28.1] - 2026-10-19

### Dodano
- Nowy zestaw obrazów dla Classic, „Kreskówka 2D”: wszystkie 534 karty w płaskim stylu kreskówki. Wybór: Gry → Classic 2014 → Obrazy kart (albo w ustawieniach).

## [0.28.0] - 2026-10-16

### Dodano
- Nowa gra Neonfall: cyberpunk w zatopionym Vesper Arc. Trzech czempionów (Iris Null, Mother Rust, Director Vale), 60 nowych kart, własne grafiki, dźwięki, muzyka, czcionki i neonowy wygląd. To domyślna gra serwera.
- Ekran „Gry”: wybór gry, zestawów grafik, dźwięków i muzyki, dodanie własnej gry z pliku .cardpack (także w przeglądarce), usuwanie pobranych.
- W grze bezpośredniej kodami znajomy może przesłać brakującą grę: zgoda, przesyłanie z postępem, sprawdzenie integralności.
- Kilka serwerów gry w ustawieniach, każdy z własnym logowaniem i znajomymi. Zalogowanie na to samo konto gdzie indziej zamyka poprzednią sesję („Zalogowano na innym urządzeniu”).
- Serwer udostępnia gry: kolejki, rangi i Arena osobno dla każdej gry; gra towarzyska na własnej grze znajomego, pobranej za zgodą.
- Sprawdzanie podpisu Androida: python3 tools/android_keystore_check.py otwiera stronę, która sprawdza sekrety GitHuba i tworzy nowy klucz.

### Zmieniono
- Silnik nic już nie wie o Hearthstone: cała gra — zasady, karty, ich logika w małym Lua, teksty, grafiki, dźwięki, rangi, zegary — mieści się w pliku .cardpack. Classic 2014 stał się takim pakietem i został sprawdzony na 7833 nagranych partiach: wyniki zgadzają się co do bitu.
- Protokół gry bezpośredniej to wersja 3: starsze wersje nie mogą grać z tą.

## [0.27.1] - 2026-10-15

### Naprawiono
- Wersje na Windows i Linuksa znów się uruchamiają: moduł zasad jest teraz dostarczany obok gry. Windows to .zip (ClassicHS.exe z plikiem .dll obok); AppImage ma go w środku. Obrazy dokumentacji nie trafiają już do gry.

## [0.27.0] - 2026-10-15

### Dodano
- Serwer gry: nowe lobby w stylu gry — pudełka talii z bohaterami, przełącznik Zwykła/Rankingowa, medal rangi z gwiazdkami, duży przycisk Graj; Arena z biletem, dużymi portretami bohaterów, draftem i ekranem przebiegu do 12 zwycięstw.
- Logowanie do serwera jest zapamiętywane: gra loguje się sama przy starcie. Gdy jesteś zalogowany, na każdym ekranie jest przycisk znajomych: kto jest online, szuka gry lub gra, zaproszenia do znajomych, okna czatu nad grą i zaproszenia do gry, które przyjmiesz z dowolnego miejsca.
- Nowy panel administratora serwera: dashboard na żywo, dziennik zdarzeń z filtrami (logowania, wiadomości, ruchy, błędy), partie z ruchami w czasie rzeczywistym, konta, rozmowy; motywy ciemny i jasny.

### Zmieniono
- Wszystkie zasady gry są teraz w jednym module w Rust: działa w grze na każdej platformie (w przeglądarce jako WebAssembly) i na serwerze; okno gry tylko rysuje. Zasady sprawdzono na 7833 nagranych partiach: wyniki zgadzają się ze starym silnikiem co do bitu.
- Gry przez serwer: serwer prowadzi partię i wysyła każdemu tylko to, co może widzieć — ukryte karty przeciwnika nigdy nie trafiają na twój komputer. Zegar tury działa na serwerze; po zerwaniu połączenia możesz wrócić do partii.
- Gra bezpośrednia kodami: obie gry sprawdzają każdy ruch; jeśli się różnią, partia kończy się dla obu z komunikatem „coś się nie zgadza” (nikt nie dostaje bana). Starsze wersje nie mogą grać z tą.

## [0.26.1] - 2026-10-15

### Naprawiono
- W pobranej grze na Windows, macOS, Linuxa i Androida „Gra sieciowa” teraz działa: można grać przez serwer gry. Gra bezpośrednia kodami nadal działa tylko w wersji przeglądarkowej.

## [0.26.0] - 2026-10-15

### Dodano
- Serwer gry (eksperymentalny, opcjonalny): Gra sieciowa → „Przez serwer gry”. Konto z hasłem, zwykłe i rankingowe gry (25 rang z 2014 roku i Legenda, gwiazdki, co miesiąc nowy sezon; ukryty ranking szuka równego przeciwnika), Arena do 12 zwycięstw lub 3 porażek, znajomi po tagu, wiadomości, zaproszenia do gry towarzyskiej i blokowanie. Serwer sprawdza każdy ruch regułami samej gry. Adres serwera jest w Ustawienia → „Serwer gry” (domyślnie ws://localhost:7377). Sam serwer (Rust, folder server/) nie jest nigdzie hostowany: uruchamiasz go sam; każde wydanie zawiera serwer dla Windows, macOS i Linuxa. Gra bezpośrednia kodami zostaje bez zmian.

## [0.25.1] - 2026-10-15

### Naprawiono
- Sekrety przeciwnika są na górze jego portretu, jak twoje (wcześniej pod nim).

## [0.25.0] - 2026-10-15

### Dodano
- Wersje na wszystkie platformy: każda wersja dostaje wydanie na GitHubie z grą na Windows (.exe), Linux (.AppImage), macOS (.zip), Android (.apk) i wersją webową (.zip). Strona ma link: „Pobierz grę”.

## [0.24.1] - 2026-10-12

### Zmieniono
- Talie podstawowe zniknęły z list talii: każda klasa ma talię klasyczną. Talia podstawowa pojawia się tylko dla klasy bez talii klasycznej (obecnie żadnej). Niezmienione talie podstawowe znikają raz z zapisanych talii; zmienione zostają.

## [0.24.0] - 2026-10-12

### Dodano
- Ustawienia → Zestaw muzyki: generowana albo otwarta (CC0) — średniowieczna muzyka z karczmy od RandomMind: „Minstrel Dance” w menu, „The Old Tower Inn”, „King's Feast” i „The Bard's Tale” w grze. Dźwięki zostają generowane.

## [0.23.3] - 2026-10-12

### Zmieniono
- Mulligan jak w oryginale: wybrane karty lecą do talii, nowe zajmują ich miejsca i zostają przed tobą („Czekamy na przeciwnika…”); gdy przeciwnik wybrał, drugiemu graczowi obok pojawia się Moneta, potem wszystkie karty schodzą do ręki w tej samej kolejności i dopiero wtedy dobierana jest karta pierwszej tury. Ręka pod ekranem mulligana jest ukryta.
- Przycisk śledzenia talii jest pod przyciskiem menu i nie zasłania już kryształów many przeciwnika.

## [0.23.2] - 2026-10-12

### Zmieniono
- Karta z Kombinacją w ręce, którą można zagrać, świeci na żółto zamiast na zielono, gdy w tej turze zagrano już kartę (Kombinacja zadziała).
- Moneta zawsze pojawia się z własną animacją — obraca się w złotym świetle i trafia do ręki — także gdy przeciwnik skończył mulligan później, i u obu graczy.

## [0.23.1] - 2026-10-12

### Naprawiono
- Przycisk wyciszania przeciwnika pokazuje stan: „Wycisz”, a gdy przeciwnik jest wyciszony — „Wyłącz wyciszenie”.

## [0.23.0] - 2026-10-12

### Zmieniono
- Mulligan: po „Potwierdź” nowe karty od razu trafiają do ręki, bez czekania na przeciwnika, i zajmują miejsca wymienionych — ręka zachowuje kolejność z ekranu mulligana; potem „Czekamy na przeciwnika…”. W sieci wszystko zostaje zgodne: tasowanie przy mulliganie używa własnego strumienia losowego każdego gracza.
- Licznik mulligana w sieci nie ma lontu: przez ostatnie 10 sekund pod „Potwierdź” świecą czerwone cyfry.
- To, na co wskazuje przeciwnik, nie gasi już twojej poświaty: zielona lub żółta zostaje, z lekkim czerwonym pierścieniem na zewnątrz.
- Karta spalona przez pełną rękę płonie tylko shaderem, bez unoszących się trójkątów.

## [0.22.0] - 2026-10-12

### Dodano
- Kolejka rozkazów: następny ruch można wydać bez czekania na koniec animacji poprzedniego — zagrać kartę, zaatakować, użyć mocy bohatera, zakończyć turę. Rozkazy czekają w kolejce (zaznaczone na żółto) i wykonują się po kolei po animacjach; to, czy rozkaz jest możliwy, sprawdza się po tych, które już czekają. Gdy rozkaz staje się niemożliwy (tura się skończyła), kolejka jest anulowana z podpowiedzią. W samouczku kolejki nie ma.

### Zmieniono
- Lont tury pali się bez kropkowanej linii popiołu za sobą.

## [0.21.1] - 2026-10-12

### Zmieniono
- Gra sieciowa: wszystko, na co wskazuje przeciwnik, świeci na czerwono — stronnicy, bohaterowie, moce bohatera, broń, sekrety i uniesiona karta w jego ręce (wcześniej tylko stronnicy, na biało).

## [0.21.0] - 2026-10-12

### Dodano
- Zasady Areny: przed bohaterami gospodarz wybiera dla obu „Jedna talia na całą Arenę” albo „Nowa talia na każdą grę”; druga opcja ma ustawienie „Gracze mogą zostawić swoją talię zamiast składać nową”. Gdy jest włączone, po każdej grze każdy wybiera „Złóż nową talię” albo „Zostaw moją talię”, a przeciwnik widzi, że gracz decyduje. Gość czeka na wybór i widzi zasady; w czasie nowego wyboru kart widać wynik.

### Zmieniono
- Arena: karty legendarne trafiają się dwa razy częściej (2 % w zwykłym wyborze, 8 % przy wyborach 1, 10, 20 i 30), epickie półtora raza częściej (7,5 % i 27 %).

## [0.20.1] - 2026-10-12

### Zmieniono
- Obrazy wyniku gry są skompresowane: pobieranie znów ma około 61 MB (64 MB w 0.20.0).

## [0.20.0] - 2026-10-12

### Dodano
- Arena ze znajomym w sieci: Gra sieciowa → Arena. Każdy bierze jednego z trzech bohaterów i składa 30 kart jak na Arenie z 2014 roku: trzy karty jednej rzadkości na wybór (podstawowe i zwykłe liczą się jako jedna), rzadka lub lepsza przy wyborach 1, 10, 20 i 30, karty klasowe półtora raza częściej, bez limitu kopii. Lista talii po prawej, krzywa many na dole po lewej, postępy przeciwnika u góry po prawej (czy wybrał bohatera, ile kart, czy gotowy; nigdy bohater ani karty). Gdy obaj naciśniecie „Gotowe”, zaczyna się seria do trzech zwycięstw; po każdej grze poczekalnia z wynikiem; Arenę można poddać albo wyjść do menu na każdym etapie.
- Wynik gry z twojej strony — Zwycięstwo!, Porażka albo Remis — na półprzezroczystym obrazie (w grze sieciowej było „Gracz N wygrywa”).

### Sprawdzono
- Remis: Piekielny ogień, który zabija obu bohaterów, daje remis, a obaj bohaterowie rozpadają się na odłamki.

## [0.19.5] - 2026-10-12

### Naprawiono
- Strona: sekcja o otwartym kodzie pokazywała „{tests}” zamiast liczby testów.

## [0.19.4] - 2026-10-12

### Dodano
- Link do strony w Telegramie, WhatsAppie, Discordzie, Slacku i innych komunikatorach pokazuje podgląd z głównym zrzutem ekranu gry (rozgrywka), tytułem i opisem.

## [0.19.3] - 2026-10-12

### Dodano
- Strona: wersja gry i blok „Co nowego” (ostatnie wpisy dziennika zmian w języku strony), sekcja „W grze”, pytania i odpowiedzi (wymagania, telefony, gdzie są zapisane talie, gra offline, instalacja jako aplikacji, co wysyła gra sieciowa, jak zgłosić błąd), sekcja o otwartym kodzie; link do dziennika zmian otwiera język strony; na telefonie strona nie przewija się już w bok.

## [0.19.2] - 2026-10-12

### Zmieniono
- Strona i README zgadzają się z grą: trening z wyborem talii i bohatera bota, dziesięć znanych talii Classic, przekaźnik gry sieciowej, narzędzia debugowania w ustawieniach, emotki słowami bohaterów, zestawy grafik kart i rewersy; kroki gry sieciowej używają nazw przycisków z gry; usunięto nieaktualne twierdzenia (zero serwerów, cała grafika rysowana kodem).

## [0.19.1] - 2026-10-12

### Zmieniono
- Strona: nowe zrzuty ekranu (historia według tur, śledzenie talii, lekcje przed misjami, narzędzia debugowania; rosyjska strona pokazuje rosyjskie zrzuty), aktualne teksty i rozmiar pobierania (około 61 MB). Na telefonie dotknięcie powiększa kartę w wachlarzu, a podwójne dotknięcie ją odwraca.

## [0.19.0] - 2026-10-12

### Dodano
- Przy pierwszym uruchomieniu gra prosi o wybór języka; język systemu jest podświetlony.

## [0.18.5] - 2026-10-12

### Zmieniono
- Losowe obrażenia w kilka celów (Arkane Pociski, Gniew Mściciela, Szalony Bombardier, Salwa, Rozwidlona Błyskawica itd.) lecą pocisk po pocisku; zdrowie celu spada z każdym trafieniem.

## [0.18.4] - 2026-10-12

### Dodano
- Nieuchwytność: stronnik jest otoczony mieniącą się złotą mgiełką, a słowo ma swoje okienko (zaklęcia i moce specjalne nie mogą go wybrać na cel).

## [0.18.3] - 2026-10-12

### Dodano
- Spalone karty (pełna ręka) i obrażenia od zmęczenia widać w historii po lewej: własny kafelek z obrazkiem i opisem po najechaniu.

### Naprawiono
- Samouczek: Kronikarza Cho nie można atakować, dopóki ma stronników.

## [0.18.2] - 2026-10-12

### Zmieniono
- Usunięto syntezę mowy: gra nie czyta już na głos imion i emotek; ustawienia Głos i Mowa zniknęły. Kwestie bohaterów pokazują się jako tekst w dymkach z ogonkiem wskazującym bohatera.

### Naprawiono
- Zaznaczone pole traciło tło pod kursorem.

## [0.18.1] - 2026-10-12

### Dodano
- Edytor sceny: strefy Sekrety i Broń, wybór, kto zaczyna, oraz żetony na liście kart.

## [0.18.0] - 2026-10-12

### Zmieniono
- Narzędzia debugowania przeniesiono do ustawień; to jeden ekran z zakładkami: „Scena” (budowanie sceny myszą: bohaterowie, mana, obrażenia, pancerz, ręka, stół, talia; obok JSON; tryb jako przyciski opcji), „Test interakcji” (gotowe scenariusze dla każdej z 534 kart, razem 1108: wybierz kartę i scenariusz, a rozegra się w prawdziwej grze ze wszystkimi efektami i dźwiękami), „Test kart” i „Test efektów”.

## [0.17.1] - 2026-10-12

### Dodano
- Po porażce portret bohatera rozpryskuje się na odłamki.
- Znaczki błyskawicy i trucizny są nieruchome i błyskają z lekkim dźwiękiem, gdy efekt się uruchamia.

### Naprawiono
- Samouczek: „Następna misja” otwiera objaśnienia na osobnym ekranie; ekran nagrody już nie blokuje.

## [0.17.0] - 2026-10-12

### Dodano
- Historia ruchów po lewej jest podzielona na tury („Tura N” w kolorze gracza); po najechaniu na ruch widać, co zrobił i komu: obrażenia, leczenie, wzmocnienia, zamrożenie, wyciszenie, śmierci, przyzwania, założoną broń oraz wywołane okrzyki bojowe i ostatnie tchnienia. Ukryte karty przeciwnika pozostają ukryte.
- Śledzenie talii ma własny przycisk obok menu: „Twoja talia” z obrazkami, ×2, przyciemnionymi zużytymi kartami i szansą dobrania każdej karty; „Zagrane przez przeciwnika”, rosnąca lista z ×2.

## [0.16.2] - 2026-10-12

### Naprawiono
- Samouczek: po wygranej „Następna misja” otwierała objaśnienia pod ekranem nagrody i ekran się blokował.

## [0.16.1] - 2026-10-12

### Dodano
- Pod przyciskiem „Koniec tury”: czas gry i, w grze sieciowej, czas pozostały do końca tury.
- Wszystko na stole podświetla się pod kursorem; broń odwraca się, gdy to nie tura jej bohatera.
- Stronnicy i bohaterowie mówią swoje kwestie (przy zagraniu, ataku, śmierci, emotkach, na początku gry, przy poddaniu), gdy jest nagranie; emotki bohaterów ich własnymi słowami.

### Zmieniono
- Lont timera to skręcony sznur z żarzącym się węgielkiem, iskrami i dymem.
- Spalona karta wypala się od krawędzi z żarzącym się brzegiem.
- Uderzenie w bohatera: większa liczba obrażeń; ponad 5 obrażeń mocniej trzęsie z ciężkim dźwiękiem.
- Bohater, który może atakować, świeci jaśniej.

## [0.16.0] - 2026-10-11

### Dodano
- Menu główne: Graj otwiera podmenu z grą sieciową, treningiem i samouczkiem.
- Trening krok po kroku: wybór talii z listy z portretami bohaterów (lub przejście do talii), potem przeciwnik z siatki 3×3, potem Graj.
- Gra sieciowa krok po kroku: imię, talia, Utwórz grę lub Dołącz; kody mają obok przycisk Kopiuj.
- Samouczek: misje z portretami bossów; przed każdą misją ilustrowane objaśnienia nowych pojęć (części karty, walka, mana, zaklęcia, okrzyk bojowy, prowokacja, szarża, ostatnie tchnienie, moc specjalna, zamrożenie, broń).
- Kolekcja i talie na jednym ekranie: po lewej wszystkie karty z zakładkami klas, filtrami typu, kosztu, rzadkości i wyszukiwaniem; po prawej talie z kopiowaniem, eksportem i usuwaniem; talię edytuje się w tym samym miejscu.

### Naprawiono
- Gra sieciowa: przekaźnik TURN dla sieci bez bezpośredniej drogi; gość czeka do 4 minut na odpowiedź gospodarza i przez cały ten czas odnawia kandydatów połączenia (wcześniej przeglądarka poddawała się po kilku sekundach).

## [0.15.3] - 2026-10-11

### Dodano
- Ekran ładowania pokazuje wersję gry.

## [0.15.2] - 2026-10-11

### Zmieniono
- Emblematy klas są proste i płaskie; miecz przy kamieniu ataku jest krótszy, wskazuje w prawo w górę, rękojeść widać w lewym dole; błyskawica pod portretem jest o połowę mniejsza; fiolka trucizny jest zielona, mniejsza i nieruchoma.
- Wyciszenie: świecące różowe wstęgi owijają portret.
- Ostatnie tchnienie: znaczek czaszki rośnie ze stronnika i unosi się.
- Stronnik z okrzykiem bojowym najpierw zajmuje swoje miejsce, potem strzałka do celu wychodzi od niego; prawy przycisk myszy lub strzałka z powrotem do ręki anuluje, a karta wraca do ręki.

### Naprawiono
- Iskry obrażeń od zaklęć czasem się zatrzymywały.

## [0.15.1] - 2026-10-11

### Zmieniono
- Kamienie many, zdrowia, ataku, pancerza i wytrzymałości są mniejsze i gładkie w środku, by liczby były czytelniejsze; znaczki pod portretem są mniejsze.

## [0.15.0] - 2026-10-11

### Dodano
- Malowane obrazki interfejsu: kryształ many, kropla zdrowia, kamień ataku z mieczem, tarcze pancerza i wytrzymałości, tarcza prowokacji, czaszka ze skrzyżowanymi kośćmi, fiolka trucizny, błyskawica, emblematy klas, obrazek zmęczenia.
- Jadowici stronnicy (Kobra cesarska, Cierpliwa zabójczyni) mają fiolkę trucizny.
- Okienko słowa kluczowego dla Szału.
- Karta wyciszonego stronnika po najechaniu pokazuje tekst przekreślony czerwonym krzyżykiem.
- Przeciążenie widać od razu: pomarańczowe kłódki nad kryształami na następną turę; zablokowany kryształ pokazuje kłódkę zamiast krzyżyka.
- Karta stworzona przez kartę na stole (Arcymag Antonidas, Ysera) leci od niej do ręki.

### Zmieniono
- Poświaty (do zagrania, wybrane, cel) są zawsze na zewnątrz wszystkich efektów karty.
- Furia wichru: podmuchy na pochylonej orbicie, za kartą i przed nią.
- Ukrycie: mgiełka, przez którą lekko widać obrazek; Zamrożenie: warstwa szronu i lodowa krawędź.
- Sekrety na portrecie bohatera są okrągłe: fioletowe u maga, zielone u łowcy, żółte u paladyna.
- Kamienie rzadkości są okrągłe, z cieniem i odblaskiem.
- Smok legendarnego stronnika obejmuje tylko górną część owalu.

## [0.14.1] - 2026-10-11

### Zmieniono
- Smok legendarnego stronnika na stole owija się wokół owalu portretu.

### Naprawiono
- W przeglądarce pierwsze Cmd/Ctrl+V nie wklejało nic zamiast skopiowanego kodu (kod znajomego, import talii).
- Gra sieciowa: czas ukrycia karty przeglądarki nie przerywa już czekania na połączenie.
- Kartę w ręce można chwycić, klikając pod podniesioną kartą, tam gdzie leżała.
- Okienka słów kluczowych znów pojawiają się po najechaniu na kartę w ręce.

## [0.14.0] - 2026-10-11

### Dodano
- 10 gotowych klasycznych talii w menu talii: Control Warrior, Midrange Shaman, Midrange Druid, Control Priest, Miracle Rogue, Midrange Paladin, Handlock, Freeze Mage, Midrange Hunter, Zoolock. Gracze z zapisanymi taliami dostają je raz.

## [0.13.0] - 2026-10-11

### Dodano
- Mulligan: wymienione karty lecą do talii, nowe na ich miejsca, moneta pojawia się, obracając się w złotym blasku, a potem cała ręka zjeżdża w dół. Karty do wymiany mają czerwoną pieczęć z białym krzyżykiem.
- Zmęczenie: ciemna karta z czaszką i obrażeniami leci z pustej talii do bohatera.
- Spalona karta (pełna ręka) pokazuje się i płonie.
- Po najechaniu na talię widać też liczbę kart w ręce tego gracza.

### Zmieniono
- Mana, którą zużyłaby karta pod kursorem, wyraźnie pulsuje, jeśli jej starcza.
- Poświata kart i przycisków do zagrania jest węższa i jaśniejsza przy krawędzi.

## [0.12.2] - 2026-10-11

### Zmieniono
- Karty do zagrania, stronnicy, moc specjalna i przycisk „Koniec tury” mają miękką, pulsującą poświatę zamiast obwódki.

## [0.12.1] - 2026-10-11

### Dodano
- Po najechaniu na kartę w ręce migają kryształy many, które by zużyła, jeśli można ją zagrać.

## [0.12.0] - 2026-10-11

### Dodano
- Efekty na stole: zaklęcia, okrzyki bojowe, ostatnie tchnienia i efekty początku oraz końca tury wysyłają pociski ze źródła do każdego celu. W chwili trafienia każdy stronnik i bohater pokazuje, co się stało: wybuch przy obrażeniach, iskry przy leczeniu, strzałki przy wzmocnieniu i osłabieniu, błysk nowego słowa kluczowego, lód, pierścień wyciszenia, dym przemiany, portal przyzwania, czaszkę ostatniego tchnienia, rozbłysk okrzyku bojowego, wir przejęcia kontroli, tarczę pancerza.
- Zmienione liczby na kartach na chwilę rosną razem ze swoim kamieniem.
- Rasa karty (Bestia, Demon, Smok, Murlok, Mech, Totem, Pirat, Nieumarły) na tabliczce na dole karty.
- Niewrażliwy stronnik świeci na biało, wokół niego krążą iskry.

### Zmieniono
- Tarcza prowokacji biegnie wzdłuż konturu portretu.
- „Twoja tura” pojawia się po efektach końca tury.

## [0.11.0] - 2026-10-11

### Dodano
- Sześć rewersów kart do wyboru w ustawieniach: Klasyczny, Horda, Druid, Arkana, Złoty, Noc.
- Laboratorium efektów w stole debugowania: dowolna karta na stole i w ręce z okienkami; słowa kluczowe, wzmocnienia, osłabienia, aury, obrażenia, wyciszenie, sen, zmiany kosztu i podświetlenia można włączać i wyłączać w każdym z 8 języków.

### Zmieniono
- Stół zmienia się w chwili uderzenia: liczby, tarcze i śmierć widać, gdy atakujący dotyka celu lub pocisk zaklęcia dolatuje, nie wcześniej. Ginący stronnik znika ze swoimi ostatnimi liczbami.

### Naprawiono
- W wersji przeglądarkowej nad tytułem menu był biały prostokąt zamiast smoka.
- Karty na stronie gry rysuje sama gra; wyglądają tak jak w grze.

## [0.10.0] - 2026-10-11

### Dodano
- Każda karta ma teraz własny wygenerowany obrazek.
- Tekst kart jest złożony ręcznie dla każdej karty w każdym języku: wiersze, rozmiar czcionki i położenie. Sprawdzanie pilnuje, by żaden tekst nie wychodził poza ramkę ani nie wchodził na kamienie; wiersze są wyrównane, liczby zostają przy swoich słowach, słowa kluczowe nie są dzielone.
- Laboratorium kart (w stole debugowania): jedna karta naraz we wszystkich 8 językach, z ramkami i listą problemów; rozmiary, położenie i wiersze można zmieniać i zapisywać.
- Stronnicy pokazują swoje zmiany w okienkach: wzmocnienia z kartą, która je dała, aury, ustawione wartości, zdobyte słowa kluczowe, Zamrożenie, Wyciszenie. Okienka słów kluczowych także w kolekcji i przy budowaniu talii.
- Karty legendarne: prosty złoty fryz ze smokiem wzdłuż górnej krawędzi karty.
- Ekran ładowania w obecnym wyglądzie menu.

### Zmieniono
- Miecz za kamieniem ataku wystaje w lewo do góry, poza krawędź karty, z dala od tekstu.
- Mocniejszy kontrast liczb na kartach, zwłaszcza wzmocnionych i uszkodzonych wartości.

### Naprawiono
- Francuski tekst niektórych kart pokazywał „|4(point,points)” zamiast „point” lub „points”.
- Na stronie gry ostatnia litera tytułu nie jest już ucięta.

## [0.9.0] - 2026-10-12

### Dodano
- Menu główne: wygenerowane tło karczmy z powolnym przybliżaniem, lecące iskry, wektorowy złoty tytuł ze smokiem i przesuwającym się blaskiem; przyciski pojawiają się jeden po drugim.
- Wygenerowane tła: mecz toczy się na kamiennej planszy na stole w karczmie, wybór talii i kolekcja znajdują się w karczmianej bibliotece, pozostałe ekrany w przyciemnionej karczmie.
- Czcionka Alegreya w interfejsie (łacina, cyrylica, greka) i drewniane przyciski w stylu karczmy z zaokrąglonymi rogami i złotą ramką; zaokrąglone pola wprowadzania, złote suwaki.
- Teksty kart zawsze mieszczą się w ramce: rozmiar czcionki jest dobierany pomiarem dla każdej karty w każdym języku. Słowa kluczowe pogrubione.
- Okienka z objaśnieniem słów kluczowych obok powiększonej karty.
- Miecz za kamieniem ataku, mały wygenerowany smok na kartach legendarnych.
- Moc bohatera obraca się po użyciu; przycisk „Koniec tury” świeci na zielono, gdy nie ma już ruchów.
- Filtr rzadkości w kolekcji i przy budowaniu talii.
- Listy talii jak w oryginale: pasek z portretem bohatera za nazwą talii, pasek z grafiką karty na liście kart talii, koszt na krysztale, wypełnienie talii jako pasek.
- Dziennik zmian otwiera się w języku gry.
- Grę można zainstalować jako aplikację (PWA) i grać w nią offline po pierwszym załadowaniu.
- Na stronie gry zrzuty ekranu są po angielsku.

### Naprawiono
- Powtarzające się lub zbyt częste zamiary przeciwnika nie obciążają już stołu; wyskakująca karta historii nie jest tworzona na nowo przy każdym ruchu myszy; potwierdzenie mulligana ustępuje timerowi i utracie połączenia; przeciągana karta pozostaje nad stołem.

## [0.8.1] - 2026-10-11

### Naprawiono (po przeglądzie)
- W grze sieciowej zegar mógł sam zakończyć nową turę, gdy jeszcze odtwarzała się animacja tury przeciwnika.
- Kliknięcie prawym przyciskiem podczas przeciągania karty anuluje je bez błędów.
- Karty z ręki nie są już rysowane nad ustawieniami, menu, mulliganem i ekranem końca gry.
- Stwór zwrócony na rękę lub przemieniony zmienia się w miejscu, zamiast „umierać” i pojawiać się jako nowa karta z talii.

## [0.8.0] - 2026-10-11

### Dodano
- Stół jak w oryginale: owalne stwory z kamieniem ataku i kroplą zdrowia, kamienna tarcza prowokacji, złoty smok nad legendarnymi, ramki kart z wstęgą nazwy i pergaminem, łukowe portrety bohaterów z herbem klasy.
- Animowane efekty na stole: szał wichru, boska tarcza, ukrycie, zamrożenie, sen, wyzwalacze, agonia, aury, wściekłość, obrażenia od zaklęć, wyciszenie.
- Przeciąganie kart: karta podąża za kursorem, stwory rozsuwają się w miejscu wstawienia, zakrzywione strzałki dla zaklęć, ataków i mocy bohatera. Wybór kliknięciami też działa.
- Animacje: dobieranie karty z talii, zagrywanie (karta przeciwnika obraca się w połowie drogi), lot zaklęć, atak stworów i bohatera, moc bohatera, śmierć, powrót na rękę, mulligan, ujawnienie sekretu, baner „Twoja tura”, kwestie z „mówiącym” bohaterem. Bot czeka na koniec animacji.
- Ręka w wachlarzu: karta pod kursorem unosi się i powiększa.
- Talia przy bohaterze: grubość zależy od liczby kart, dokładna liczba po najechaniu kursorem.
- Menu w kształcie koła zębatego w prawym górnym rogu: historia, deck tracker, ustawienia, poddanie się. Emocje — prawym przyciskiem na własnym bohaterze, „Wycisz” — na bohaterze przeciwnika.
- Pasek historii po lewej: obrazki zagranych kart, po najechaniu — karta, po kliknięciu — historia tekstowa.
- W grze sieciowej widać, gdzie patrzy przeciwnik: uniesiona karta w jego ręce, jego czerwona strzałka, podświetlenie stwora.
- Obrazy kart: wygenerowane ilustracje (lokalny Codex), oryginalna grafika (tylko do gry lokalnej) i własne zestawy — dowolny folder w `art/`; wybór w ustawieniach. Tam, gdzie nie ma obrazka, jest rysowana grafika, osobna dla każdej karty.
- Ustawienie szybkości animacji: od normalnej do 4 razy szybszej.
- Podstawowa talia dla każdego bohatera przy pierwszym uruchomieniu.
- Ikony klas w kolekcji, wyborze bohatera i przeciwnika; filtry kosztu — kryształy many.
- Strona gry w 8 językach, z obrazkami kart, portretami bohaterów, wachlarzem kart, iskrami i licznikami.

### Zmieniono
- Nowa muzyka w duchu karczmy: szarpane lutnia i harfa, flet, pad, bas, tamburyn i shaker, echo i pogłos. Menu — spokojny walc, w walce trzy różne utwory po 60–90 sekund. Każdy mecz zaczyna się od utworu innego niż poprzednio, po zakończeniu utworu gra następny.
- Kryształy many zamiast tekstu „Mana 3/5”.

## [0.7.0] - 2026-10-11

### Dodano
- Strona gry na GitHub Pages: https://pycz2.github.io/classichs/ — animowany nagłówek, funkcje, galeria zrzutów ekranu, rosyjski i angielski; grę można uruchomić bezpośrednio na stronie.
- `README.md` ze zrzutami ekranu, funkcjami, budowaniem i budową projektu.
- `tools/build_site.sh`: budowanie strony i publikacja w gałęzi `gh-pages`.

### Zmieniono
- Przykład na stole debugowania to pozycja pokazowa: sekret, broń, prowokacja, legendarne stwory, pełna ręka.
- Rosyjskie kwestie bossa pierwszej misji używają oficjalnego imienia „Wyżer”.

### Naprawiono
- Znaki, których nie ma w czcionce, wyświetlały się jako kwadraty: ikony stworów (agonia, wyzwalacz, wyciszenie) są teraz wektorowe, strzałka — ASCII. Test sprawdza, że czcionka zawiera każdy znak interfejsu i tłumaczeń.

## [0.6.0] - 2026-10-11

### Dodano
- Interfejs w 8 językach: English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski. Domyślnie język systemu; zmiana języka w ustawieniach następuje od razu, bez restartu.
- Ekran ustawień (z menu i z meczu): język, głośność muzyki, dźwięków i głosu, lektor, drżenie ekranu, pełny ekran, nazwa gracza.
- Wektorowa grafika dla każdej karty, bohatera i mocy bohatera: motyw według nazwy, rasy, typu i klasy (ogień, lód, yeti, owca, murloc, broń i inne).
- Dźwięki zdarzeń na stole i dwie melodie (menu i walka); wszystkie dźwięki są syntezowane, bez zewnętrznych plików.
- Lektor z głosem systemowym w języku interfejsu: nazwy legendarnych stworów i nowych bohaterów, emocje, kwestie bossów samouczka.
- Dziennik zmian: kliknięcie wersji w rogu menu otwiera całą historię zmian gry.
- Deck tracker w meczu: własna talia, pozostałe karty z szansą dobrania każdej jako następnej, karty zagrane przez przeciwnika. Każdy widok można ukryć; wybór jest zapamiętywany.
- Zegar tury w grze sieciowej: 75 sekund, w ostatnich 15 sekundach pali się lont; po upływie czasu tura kończy się sama.

### Zmieniono
- Historia tur oznacza początek tury na podstawie zdarzenia, a nie tekstu; panel historii nie przeskakuje w dół, gdy gracz czyta stare wpisy.
- Przyczyny desynchronizacji i domyślna nazwa gracza są tłumaczone.

### Naprawiono
- Przycisk „Poddaj się” nie zmieniał się w „Menu” po zakończeniu gry.

### Naprawiono (po przeglądzie)
- Historia tur po otwarciu pokazuje nowe tury.
- Zmiana języka w meczu zmienia też nagłówki deck trackera i historii, nazwę bota i otwarte okna.
- Długie teksty kart nie wychodzą poza ramkę.

## [0.5.0] - 2026-10-11

### Dodano
- Samouczek: sześć misji Jainą, jak w oryginale — Wyżer, Mełko Gromiłło, Wiedziciel Czo, Król Mukla, Hemet Nesingwary, Illidan Burzogniewny.
- Podpowiedzi krok po kroku, kwestie bossów, zasady pierwszych misji (nie można przegrać, nie można zakończyć tury z niewykorzystaną maną lub atakiem), moc bohatera odblokowuje się w piątej misji.
- Karty bossów samouczka: Wyżer MIAŻDŻYĆ!, Beczka, Stąpnięcie, Wola Mukli, Transcendencja, Płomienie Azzinotha, Wybuch płomieni i inne.
- Ekran nagrody po zwycięstwie; postęp samouczka jest zapisywany, ukończone misje można rozegrać ponownie.

## [0.4.0] - 2026-10-11

### Dodano
- Gra sieciowa w przeglądarce bez własnego serwera: WebRTC bezpośrednio między przeglądarkami, publiczny STUN Google. Gospodarz tworzy kod zaproszenia, gość odpowiada kodem odpowiedzi; kody można przekazać dowolnym komunikatorem.
- Synchronizacja meczu: obie strony sprawdzają stan gry po każdej turze; przy rozbieżności, złej wersji gry lub zerwaniu połączenia wyświetlany jest zrozumiały komunikat.
- Nazwa gracza (widoczna dla przeciwnika), 6 emocji i przycisk „wycisz przeciwnika”.

### Naprawiono (po przeglądzie)
- Mulligan w grze sieciowej wybierają obaj gracze jednocześnie.
- Pewniejsze łączenie przez różne sieci: gra czeka, aż przeglądarka znajdzie adres zewnętrzny; jest limit czasu połączenia z podpowiedzią.
- Zrozumiałe komunikaty: „przeciwnik wyszedł”, „inna wersja gry”, „różne dane kart”, „desynchronizacja”.
- Emocji nie można wysyłać częściej niż raz na 1,5 sekundy; „wycisz” od razu ukrywa pokazaną emocję.

## [0.3.0] - 2026-10-11

### Dodano
- Kolekcja: wszystkie 382 karty, strony po 8 kart, zakładki klas, filtr kosztu, wyszukiwanie, powiększona karta po najechaniu kursorem.
- Talie: nieograniczona liczba, tworzenie, edycja, kopiowanie, usuwanie; zasady Hearthstone (30 kart, 2 kopie, 1 legendarna, tylko własna klasa i neutralne).
- Talie są zapisywane w przeglądarce i zostają po ponownym uruchomieniu; uszkodzony plik nie przepada, tylko jest odkładany do `decks.bad.json`.
- Kody talii Hearthstone: eksport w formacie Classic; import kodów formatów Classic, Standard i Wild, w tym starych talii z lat 2014–2016 z oryginalnymi kartami oraz tekstu skopiowanego z klienta.
- Trening: wybór własnej talii; niepełnej talii nie można uruchomić.

### Naprawiono (po przeglądzie)
- Błąd importu kodu jest pokazywany w oknie importu.
- Talia z nieistniejącą już kartą otwiera się i można ją edytować; gracz dowiaduje się, że plik talii był uszkodzony (kopia jest zachowana).
- Importowane są kody talii z innymi wyglądami bohaterów (Magni, Medivh itd.) i kody z tekstu z nagłówkiem w pierwszej linii.
- Talia jest zapisywana po każdej zmianie, a nie tylko po naciśnięciu „Done”.

## [0.2.0] - 2026-10-11

### Dodano
- Menu główne, wybór klasy do treningu, podstawowe talie dziewięciu klas.
- Stół gry: bohaterowie, moce bohaterów, broń, sekrety, stoły, ręce, mana; mulligan, Wybierz jedno, wybór Tropienia, ekran końca gry.
- Sterowanie myszą: karta → wariant → miejsce na stole → cel; atak; moc bohatera; podpowiedź z powiększoną kartą.
- Proste efekty: wyskakujące liczby obrażeń i leczenia, cień zniszczonego stwora, drżenie ekranu przy silnych obrażeniach.
- Bot do treningu: sprawdza działania na kopii gry i wybiera najlepsze.
- Historia tur w trakcie meczu: wszystkie tury od początku, bez limitu długości; cudze dobrane karty są ukryte.
- Stół debugowania: scenariusz w JSON, wyszukiwanie karty i dodawanie jej na rękę, na stół lub do talii; gra z botem lub za obie strony; przycisk „Pozycja → JSON”.

### Naprawiono (po przeglądzie)
- Stwora można postawić między innymi, klikając sąsiedniego stwora.
- Historia nie pokazuje przeciwnikowi kart odrzuconych przez Tropienie.
- Stół debugowania zgłasza błędne typy pól scenariusza i nie uruchamia zepsutego meczu.
- Poddanie meczu wymaga potwierdzenia.
- Bot szybciej myśli w dużych pozycjach.

### Naprawiono
- Sekret jest traktowany jak zaklęcie: widzą go Żmij many, Arcymag Antonidas, Dziki piromanta, Licytator z Gadżetonu, Nauczycielka Purpurowych, Manoholiczka; Kontr-zaklęcie anuluje sekret.
- Szaleństwo cieni: skradziony stwór może atakować, nawet jeśli atakował w poprzedniej turze właściciela.
- Tropienie nie odrzuca kart, których gracz nie widział.
- Mulligan: wynik nie zależy od kolejności, w jakiej gracze potwierdzili wybór (ważne w grze sieciowej).
- Poddać się można w dowolnym momencie, także w turze przeciwnika i podczas mulligana.
- Scenariusze zachowują koszt kart na ręce, stan bohatera i licznik zagranych stworów; błąd w scenariuszu daje komunikat, a nie awarię.
- Świetlista istota nie zależy od kolejności aur; Ukrycie nie zdejmuje własnego Ukrycia stwora; Wężowa pułapka nie działa przy pełnym stole.
- Niepoprawne działanie (np. z sieci) jest odrzucane bez zmiany stanu.

## [0.1.0] - 2026-10-11

### Dodano
- Szkielet projektu Godot 4.7 i program uruchamiający testy.
- Dane 382 kart kolekcjonerskich formatu Classic (czerwiec 2014), tokenów i kart samouczka w 14 językach.
- Silnik: początek meczu, mulligan, Moneta, tura, mana, Przeciążenie, Wyczerpanie, palenie kart, odmrażanie.
- Silnik: pełna historia meczu (`history`) — każde działanie i wszystkie jego zdarzenia od początku meczu.
- Silnik: zagrywanie kart, Okrzyk bojowy, Kombinacja, Wybierz jedno, sekrety, broń, ataki, Prowokacja, Ukrycie, Szał wichru, moc bohatera, lista dozwolonych działań.
- Silnik: scenariusze — budowanie dowolnej pozycji z JSON i zapisywanie bieżącej pozycji do JSON (podstawa stołu debugowania).
- Karty: moce bohaterów wszystkich 9 klas, INFERNO!, Igła umysłu, Strzaskanie umysłu, Moneta.
- Karty: neutralne Basic (43).
- Karty: neutralne Classic COMMON (40).
- Karty: neutralne Classic RARE (36).
- Karty: neutralne Classic EPIC (11).
- Karty: neutralne legendarne, nagrodowe i promocyjne (27) oraz ich tokeny: Banany, karty Sen, Power Chord, wynalazki Gelbina, Uzdrawiający totem.
- Karty: Druid (25) i warianty Wybierz jedno.
- Karty: Hunter (25), sekrety łowcy, Tropienie.
- Karty: Mage (25), sekrety maga.
- Karty: Paladin (25), sekrety paladyna.
- Karty: Priest (25).
- Karty: Rogue (25), Kombinacja.
- Karty: Shaman (25), Przeciążenie.
- Karty: Warlock (25), Lord Jaraxxus.
- Karty: Warrior (25). Wszystkie 382 karty kolekcjonerskie formatu Classic są zaimplementowane.
- Kontrola kompletności: każda karta z efektem ma hak; 1000 losowych meczów bez błędów; silnik działa w wersji web, skrót zgodny z natywnym.
