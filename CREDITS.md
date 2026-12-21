# Projekt-47 · Atlas 3D

Pôvodná hra – Wondris404. Modely stavieb a techniky, pôvodný betónový bunker, nové rendery a povrchy vytvorila Astra v Blenderi pre tento projekt. Ide o samostatnú úpravu modelov verzie cd4aa08. Názvy starších priečinkov a súborov ostali pre kompatibilitu. V tejto verzii sa používajú nové GLB lodí, lietadiel, bunkra, mesta a priemyselnej haly. Staršie zdroje a autorské údaje sú zaznamenané v PREDCHADZAJUCE-ZDROJE.md.

Postava je úprava Animated Zombie Pack od Quaternius (CC0 1.0, https://quaternius.com/packs/animatedzombie.html). Zachovaná kostra a šesť animácií. Nové sú materiály, prilba, reflexné prvky a výbava.

Kartografia – Natural Earth a údaje hry Projekt-47. Výšky – Mapzen Terrain Tiles, Terrarium z4, z8 a z12. Global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey. Úplná atribúcia jednotlivých zdrojov je v terrain-attribution.md (https://github.com/tilezen/joerd/blob/master/docs/attribution.md). Reliéf je vizuálne zvýraznený.
## Lokálna verzia Atlasu a rozhrania
Projekt-47, Wondris404. Astra vytvorila pre tento projekt šesť snímok modelov letiska a jadrovej elektrárne z vlastnej procedurálnej geometrie, sadu vektorových značiek, farebnú paletu krajín a úpravy rozhrania. Geografický podklad, pôvodné logo, písma a ostatné zdroje zostávajú v pôvodnom režime použitia.

## Štáb – herné rozhranie
Vlajky pochádzajú zo súboru flag-icons od Lipisa (MIT, https://github.com/lipis/flag-icons). Licencia je priložená v assets/ui/metal/LICENSE.txt. Astra pripravila povrchy panelov, úpravu vlajok a medailóny s pôvodnými symbolmi Projektu-47.

## Dunaj

Pôvodné ikony a povrchy v assets/ui/dunaj vytvorila Astra pre Projekt-47. Súčasťou balíka nie sú grafické prvky z referenčných hier.

Projekt 47 – HD hranice
Obrysy mapy a kliknutia na územia používajú spoločné polygóny zo súboru data/atlas/borders50.json. Zoznam krajín aj ekonomické dáta ostali pôvodné. Hranice sú zjednodušené pre hernú mierku, bez katastrálnej presnosti. Malé ostrovy sú redukované. Prekreslenie geografických obrysov môže ovplyvniť výber krajiny pri hranici a pobreží v porovnaní s pôvodnou verziou.

Zdroj zemepisných obrysov – Natural Earth, Admin 0 Countries 1:50m, public domain.
https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_50m_admin_0_countries.geojson
Výškové dáta ostali pôvodné. Textúra sveta 8192 × 4096 a Karpát 5120 × 5120 má dvojnásobný rozmer v oboch osiach. Hranice sa v Godote kreslia vo veľkosti podľa aktuálneho priblíženia.
V Godote 4.7 otvor project.godot a po importe spusti hru. Zvoľ Mapa → 3D skúška. Na začiatku môže editor pri importe HD textúr vyžadovať viac pamäte.

## Svet • 3D terrain and gameplay masks
NOAA National Centers for Environmental Information (2022). ETOPO 2022 15 Arc-Second Global Relief Model, surface elevation. https://doi.org/10.25921/fd45-gt74
Natural Earth, public domain. 1:10m land, lakes, rivers and lake centerlines, 1:50m Admin 0 countries (Australia). https://www.naturalearthdata.com/
Heights are quantized and generalized. Terrain classes, rendering, vegetation and seasonal snow appearance are game approximations.
