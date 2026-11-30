# Loaden City Tycoon (Roblox)

Begin met een klein perceel en bouw het uit tot een metropool.

## Hoe het werkt

- Je start met 100 munten en één stuk land (6x6 vakjes) in een grote open wereld.
- Kies een gebouw onderin, beweeg de muis over je land en klik om te bouwen. `Q` of `X` annuleert.
- De voordeur komt vanzelf aan de kant van de weg. Wil je zelf kiezen, druk dan op `R` of de knop "Draai" (auto, ↑, →, ↓, ←). Het gele pijltje bij het spookblok laat zien waar de deur komt.
- **Wegen**: elk gebouw moet aan een weg liggen, anders verdient het niets. Sleep met de linkermuisknop om een weg te bouwen. Kort rechts klikken haalt de laatst gebouwde weg weer weg, met al je geld terug.
  - Soorten wegen: Zandpad (goedkoop), Straat (stoep, zebrapaden en een werkend stoplicht bij kruispunten: auto's stoppen bij rood), Dorpsstraat (rode klinkers), Laan met bomen (woning ernaast +10%, rotonde op een kruising) en Snelweg (winkels, eten, industrie en kantoren tot 2 vakjes +15%, huizen ernaast −15%).
  - Sleep je een andere soort weg over een bestaande weg, dan wordt die vervangen en krijg je het geld van de oude weg terug.
- Elk gebouw levert elke seconde munten op. Een duurder gebouw levert altijd meer op. Huizen en flats brengen inwoners.
- **Stroom**: gebouwen met genoeg stroom verdienen +50%. Bouw windmolens en centrales (tab Energie).
- Met meer inwoners stijgt je stad: Gehucht, Dorp, Stad, Grote stad, Metropool. Elk niveau ontgrendelt nieuwe gebouwen (1000 verschillende gebouwen: 40 soorten in 25 uitvoeringen, in 7 categorieën).
- **Buren-bonus**: waar je bouwt telt. Een gebouw verdient meer of minder door wat ernaast staat (elke regel telt één keer per gebouw):
  - Parkje naast een woning: woning +50%.
  - Flat of Woontoren naast een Bakkerij of Café: winkel +30%.
  - Industrie (boerderij, magazijn, recycling, kerncentrale) naast een woning: woning −25%.
  - Kerkje binnen 2 vakjes van een woning: woning +15%.
  - Politiebureau en Brandweerkazerne binnen 6 vakjes: elk gebouw +25% per voorziening.
  - Ziekenhuis (8 vakjes) en School of Bibliotheek (6 vakjes): woning +25% per voorziening.
  - Vrije tijd (4 vakjes) en Winkels of Eten (3 vakjes): woning +15% per voorziening.
  - Kolencentrale binnen 3 vakjes van een woning: woning −30%.
  - Tijdens het bouwen zie je boven het spookgebouw de bonus. Buren die helpen worden groen, buren die hinderen rood.
  - De regels staan in `Config.NeighborRules` in `src/shared/Config.luau`.
- Met "Land kopen" koop je een stuk land naast je eigen stad, in elke richting. Hoe meer land je hebt, hoe duurder het volgende stuk.
- Met "Slopen" breek je een gebouw af en krijg je de helft van de prijs terug.
- **Landschap**: elke stad ligt in een eigen dal met heuvels eromheen, een rivier en een meertje met strand. Op land en strand kun je bouwen. Land met heuvels kun je niet kopen.
- **Bruggen**: een weg over water wordt vanzelf een brug (50 munten per stuk in plaats van 10). Tijdens het slepen is een brugstuk blauw.
- **Verkeer**: er rijden auto's over je wegen: hatchbacks, sedans, SUV's, sportauto's, busjes, taxi's, ijscowagens en pizzabusjes. Ongeveer één auto per 3 stukken weg (maximaal 30). Ga voor een auto staan en vraag of je mag rijden, of stap in een geparkeerde auto (E). Springen = uitstappen.
- **Vissen**: bij het meer in je dal staat een visplek met een steiger. Pak een hengel uit het rek, klik op het water om te werpen en klik als je "!" ziet. Houd dan de muis (of spatie) ingedrukt om de vis in je net te houden. Er zijn 14 vissen, van Bliek tot Koning Snoeshaan; de Lichtvis bijt alleen 's nachts. Verkoop je emmer (max 20 vissen) bij visboer Bert. Aas en de Gouden Hengel geven meer kans op zeldzame vissen. Alles wat je vangt komt in je Visboek.
- **Uitjes**: een ziplijn van de toren op de heuvel naar het meer (plons!), 15 gouden sterren per dal om te zoeken (+100 als je ze allemaal hebt), en eten en drinken uit de winkels dat je even sneller of hoger laat springen. Met de ballon zweef je.
- **Naar binnen**: deuren gaan open als je ervoor staat. Loop erdoor of druk `F` om naar binnen te gaan. Elk soort gebouw heeft een eigen kamer met meubels: je kunt zitten, tv kijken, een film zien in de bioscoop, piano spelen, darten en in winkels eten kopen. Loop door de deur of druk op "Naar buiten" om weer buiten te komen.
- Je loopt vrij rond in de wereld en ziet de steden van andere spelers.
- Voortgang wordt automatisch opgeslagen (DataStore).

## Starten (makkelijkste manier, zonder Rojo)

1. Open Roblox Studio en maak een nieuwe **Baseplate**-place.
2. Open het bestand `installeer.lua` op GitHub, klik op "Raw" en kopieer alles (Ctrl+A, Ctrl+C).
3. Zet in Studio de Command Bar aan: tabblad **View** > **Command Bar**.
4. Plak de tekst in de Command Bar en druk op **Enter**.
5. Druk op **Play**.

Na elke update van de code plak je `installeer.lua` opnieuw; de oude scripts worden vervangen.

Opslaan van voortgang: Game Settings > Security > "Enable Studio Access to API Services".
Zonder die instelling werkt het spel nog steeds, maar zonder opslaan.

## Starten met Rojo (voor gevorderden)

Voer in deze map `rojo serve` uit en klik in Studio op Connect in de Rojo-plugin.

## Structuur

- `src/shared/Config.luau`: gebouwen, niveaus, prijzen (hier balanceer je).
- `src/shared/Gebouwen.luau`: hoe elk gebouw eruitziet, met per gebouwtype een eigen functie (ramen, deuren, daken, borden). Ook de dag/nacht-cyclus met verlichte ramen.
- `src/shared/Landschap.luau`: heuvels, rivieren, meren, strand en bomen. Hier staat ook wat een brug kost.
- `src/client/Verkeer.client.luau`: de auto's op de wegen.
- `tools/bouw.py`: maakt `installeer.lua` en `LoadenCityTycoon.rbxlx` opnieuw uit `src/` (`python3 tools/bouw.py`).
- `src/server/Main.server.luau`: wereld, economie, plaatsen, opslaan.
- `src/client/Client.client.luau`: HUD en bouwmenu.
