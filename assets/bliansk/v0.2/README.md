# Błiańsk v-0.2

[Stiahnuť scény v Blenderi](https://github.com/Wondris404/Projekt-47/releases/tag/B%C5%82ia%C5%84sk-v-0.2) · [Kontrolné súčty](SHA256SUMS.txt)

![Hlavná ulica od priechodu pre chodcov](Glowna-02.png)

## Hlavná ulica

Otvor `Glowna-02.blend` v Blenderi 5.3.1. Kamera je vo výške očí. Na chodníku pred kvetinárstvom sú dva trojposchodové stojany s tridsiatimi kvetináčmi. Pri kaviarni pribudli stoly, stoličky a porcelán. Výklady majú samostatné osvetlenie, police a tovar. Na priečeliach sú čísla domov, zvončeky, nástenné svietidlá a odkvapy. Na vozovke pribudli vpuste a poklopy.

![Detail kvetinárstva](Flora.png)

## Mapa a sektory

Mapa má 20 × 16 km. Obsahuje 69 324 umiestnení vrátane 47 456 budov z 26 zdieľaných typov. Šestnásť typov má upravené strechy. Spolu tvoria 42 600 umiestnení. Na šikmých strechách pribudli komíny a na vybraných mestských domoch aj vikiere. Paneláky a haly majú strešné výstupy a ventiláciu.

![Strešné detaily mestských domov](Strechy.png)

| Súbor | Oblasť | Umiestnenia |
|---|---|---:|
| S1.blend | Centrum | 20 433 |
| S2.blend | Prístav a lodenice | 5 804 |
| S3.blend | Nábrežie a Mierzeja | 19 408 |
| S4.blend | Sídliská a vily | 13 420 |
| S5.blend | Górki a klinika | 6 024 |
| S6.blend | Vidiek a letisko | 4 235 |

## Úpravy v Blenderi

V samostatnom súbore `Glowna-kit.blend` je kolekcia `COL_Glowna_02`. Použi File → Append → Collection. Počiatok kolekcie je v súradniciach ulice. Chodník je vo výške 0,14 m. Priamo v Glowna-02 už kolekcia je.

Zdrojové skripty predpokladajú predchádzajúcu scénu. `detail.py` vytvára novú kolekciu a zapisuje knižnicu do pracovného priečinka. `pose.py` upravuje ruky postáv a svetlá výkladov. Funkcia `install(bpy.context.scene)` v `roofs.py` spracuje každú zdieľanú sieť raz. Pri úprave si vytvor kópiu scény.

## Rozsah kontroly

Všetkých 13 scén sa znovu otvorilo v Blenderi. [Merania](kontrola.json) uvádzajú zdrojové siete pred modifikátormi, bez násobenia počtom inštancií. Bodové siete pre umiestnenia nepotrebujú UV. Kontrola jednej kaviarenskej zostavy prešla s upozorneniami na skryté dotykové plochy a mnohouholníky. Vizuálny detail Hlavnej je lokálny. Ostatné štvrte používajú opakované modely. Kolízie, priechodnosť každého interiéru, výkon a import celej mapy do Godotu zostávajú neoverené.

Podklady pripravili Kim a Giovanni, revíziu a doplnenia Astra. Scény používajú materiály Poly Haven a postavy MPFB / MakeHuman. Priečinok zostáva mimo automatického importu do Godotu.
