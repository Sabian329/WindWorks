# WindWorks 0.3.0

Natywna gra offline dla Maca z Apple Silicon i macOS 14 lub nowszym. Projekt korzysta ze Swifta, SceneKit i AppKit. Aplikacja ma lokalny podpis ad hoc. Paczka do instalacji na własnym Macu nie ma podpisu Developer ID ani notaryzacji.

## Uruchomienie

- Kliknij dwukrotnie **Graj.command** w Finderze. Skrypt sprawdza, czy pliki projektu się zmieniły. Do przebudowy używa narzędzi wiersza poleceń Xcode. Zamknij poprzednią grę przez ⌘Q przed uruchomieniem nowszej wersji.
- **WindWorks.app** uruchamia ostatnią zbudowaną wersję bez kompilacji.
- **dist/WindWorks-0.3.0.pkg** instaluje grę w Aplikacjach. Wystarczy uruchomić instalator tylko wtedy, gdy chcesz zainstalować lub zaktualizować tę kopię.
- **Instalator.command** buduje nową paczkę z bieżących źródeł.

## Grafika

Na ekranie startowym lub w pauzie (Esc) kliknij **Grafika** albo naciśnij **G**. Strzałki góra i dół wybierają wiersz, a lewo i prawo zmieniają wartość. Możesz też klikać strzałki po bokach wartości. Esc zamyka ustawienia.

Domyślny profil to **Wysoki**. Na słabszym Macu zacznij od **Oszczędnego** z limitem 30 FPS. Dostępne są też **Średni** i **Ultra**. Osobno ustawisz cienie, wygładzanie krawędzi, cienie kontaktowe, zasięg widzenia, trawę i limit 30, 60 lub 120 FPS. Gra zapisuje zmiany automatycznie w `~/Library/Application Support/WindWorks/graphics.json`.

## Jak rozegrać zmianę

1. **Hala** — podejdź do komputera klawiszami WASD. Naciśnij E i zatwierdź zlecenie Enterem. Przy regale bierz sprzęt przez F, a przy tylnych drzwiach busa załaduj go przez G. Powtórz dla czterech przedmiotów. Otwarta brama jest po prawej stronie regału.
2. **Trasa** — wejdź do busa przez E. Jedź za znacznikiem. Hamuj spacją. Po zatrzymaniu wysiądź przez E, odbierz sprzęt przy bagażniku przez F i podejdź do wejścia wieży.
3. **Dół wieży** — wejdź przez E. Podejdź do komputera STOP i ponownie naciśnij E. Gdy wirnik się zatrzyma, stań na środku platformy.
4. **Przejazd** — wybierz E dla windy lub L dla drabiny. Przytrzymuj W albo S. W windzie możesz również trzymać myszą przyciski Góra i Dół po prawej stronie. Po puszczeniu ruch ustaje. Przytrzymaj prawy przycisk myszy, by się rozejrzeć w windzie. Na końcu trasy naciśnij E, żeby wysiąść.
5. **Gondola i dach** — odwróć się od przekładni w stronę oznaczonej drabiny. Naciśnij E i trzymaj W, żeby wyjść przez właz. S pozwala się cofnąć. Na dachu podejdź do stanowiska i naciśnij E. Podejdź do oznaczonej krawędzi, naciśnij E i trzymaj Z, żeby przesunąć się nad łopatę i rozpocząć zjazd.
6. **Liny** — Z opuszcza, Q podciąga, Shift przyspiesza. Po puszczeniu klawisza postać wyhamuje. A i D przesuwają na boki, spacja rozkołysze postać. R stabilizuje pozycję lub ją odblokowuje.
7. **Dokumentacja** — przy ubytku ustabilizuj pozycję przez R i naciśnij E. Wybierz aparat (5), umieść ubytek w środku kadru i kliknij lewym przyciskiem myszy. Wybierz dalmierz (6), skieruj czerwony punkt na uszkodzenie i kliknij, żeby zapisać wysokość nad ziemią. Po zebraniu obu danych naciśnij E.
8. **Naprawa** — trzymaj lewy przycisk myszy i prowadź narzędzie po ubytku. Kolejne etapy to szczotka (1), szlifierka (2), szpachelka (3) i wałek (4). Tab otwiera widok sprzętu. Aby zmienić wysokość pracy, użyj Esc, odblokuj pozycję przez R i przesuń się na linach. Po ustabilizowaniu przez R naciśnij E, żeby wznowić pracę.
9. **Poprawki** — narzędzia działają też na zdrowej powierzchni z przodu pionowej łopaty. Niebieskie ślady farby usuń szczotką. Rysy po szlifierce wypełnij szpachelką i zamaluj wałkiem. Jeśli po czterech etapach zostały ślady, możesz je poprawić lub zakończyć przez E. Pozostawione ślady obniżają ocenę w raporcie. Wypłata pozostaje stała.
10. **Powrót** — trzymaj Z aż do ziemi, odepnij się przez E i podejdź do busa. Jeśli zjedziesz przed ukończeniem naprawy, możesz wrócić na liny przez E. Druga droga prowadzi przez dach. Przytrzymaj Q aż do powrotu na dach, przy włazie naciśnij E i trzymaj S. W gondoli wróć na platformę, wybierz E lub L i trzymaj S. Na dole wysiądź przez E i wyjdź z wieży. Przy busie prześlij raport przez E i Enter.

Ostatnie zdjęcie z każdej turbiny znajdziesz w `~/Library/Application Support/WindWorks/Zdjecia/`. Gra zapisuje pliki JPEG pod kodem turbiny, np. `WT-014.jpg`. Raport pokazuje miniaturę.

Mechanika lin i fikcyjne nazwy sprzętu służą wyłącznie rozgrywce. Gra nie zawiera instruktażu prac wysokościowych.

## Skróty

| Klawisz | Działanie |
| --- | --- |
| WASD, Shift | Ruch i bieg |
| Mysz, strzałki | Widok |
| V | Widok pierwszoosobowy lub trzecioosobowy podczas chodzenia, w wieży i na linach |
| C | Widok z kabiny lub zza busa |
| Tab, 1–6 | Ekwipunek, narzędzia, aparat i dalmierz |
| T | Wskazówka od pobliskiego pracownika |
| M, U | Mapa, dźwięk |
| Esc | Pauza, zamknięcie panelu lub powrót z naprawy |
| Esc, N, Enter | Nowa gra po potwierdzeniu w menu pauzy |
| ⌘Q | Zakończenie gry |

Gra zapisuje postęp w `~/Library/Application Support/WindWorks/progress.json`. Obie wersje korzystają z tego samego zapisu. Można kontynuować grę z wersji 0.1 i 0.2. W ukończonej kampanii wybierz nową grę, jeśli chcesz ponownie rozegrać zlecenia.

## Zakres i testy

Do rozegrania są trzy zlecenia naprawy łopaty na mapie o boku około 2 km. Budynki przy trasie tworzą scenerię. Postacie poruszają się po wyznaczonych trasach i udzielają wskazówek. Sprzęt linowy działa jako zestaw, a przygotowanie stanowiska jest pojedynczą interakcją.

- `./test.sh` sprawdza trzy zlecenia, sterowanie windą, zmianę kamery, wyjście na dach, zjazd do ziemi, dokumentację, uszkodzenia powierzchni, ustawienia grafiki, wypłaty, zapis i reset.
- `./test.sh --preview` tworzy też programowe podglądy w `.build`. Kopie są w folderze Podglad. Podglądy przybliżają oświetlenie i nie renderują efektów GPU takich jak dynamiczne cienie i okluzja otoczenia.
- `WindWorks.app/Contents/MacOS/WindWorks --check-scene` sprawdza budowę sceny w skompilowanej aplikacji bez otwierania okna.
# WindWorks
