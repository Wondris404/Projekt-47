# Błiańsk v-01 — prvý dizajn budov, prostredia a postáv

Pre Ondreja. Kim. Blender 4.5.17, Cycles, jednotky metre. Nadväzuje na hmotu v [report.md](report.md). Súbor, ktorý toto nesie, je [bliansk-hmota.blend](bliansk-hmota.blend).

## Čo je prvý dizajn

Každý typ budovy má jedno priečelie. Sieť je zdieľaná, takže každý kus toho typu v meste nesie ten istý návrh. Dvere sú 2,1 × 0,9 m. Výklad v starom meste je v prízemí vysokom 4,2 m. Panel má pásové okná a vchod každých 15 m. Colnica má plochú vežu a svetlý ciferník, bez ihlice a bez kríža.

Okná a dvere sú dosky na stene. Otvor v múre príde, keď sedí tento krok. Hlava postavy je hranol. Tvár, rig a dav v celom meste sú ďalší krok.

## Limit

Unikátne priečelie na každú z 72 927 adries sa do pamäte nezmestí. Predchádzajúci beh, jeden objekt na dom, render zhodil. Preto je v-01 sada typov, nie 72 927 kresieb.

Postavy sú siedmi dospelí. Na skúšobnej ulici stoja siedmi, nie zástup v každej štvrti. Prostredie v tomto kroku je borovica, čln, kamión, lampa, lavička, poller a chodník na skúšobnej ulici. Zem, more, polia a les ostávajú z hmoty. Stebľá trávy a vlny sú neskôr.

## Domy

Tehla, omietka, zelená, úzky dom, vyšší dom, tmavý dom Górki, chata, vila. Prízemie má dvere a výklad, nad ním pás na vývesku, vyššie pravidelné okná, sedlová strecha.

![Rad domov](report/d-domy.png)

Pri dverách stojí človek vysoký 1,78 m. Dvere sú vyššie ako on. Lampa je pri obrubníku. Strecha päťposchodového domu je v hornom okraji tohto záberu. Z ulice, v úrovni očí, má ostať nad záberom. To overuje ulica nižšie.

![Priečelie a miera](report/d-priecelie.png)

## Práca a prístav

Sklad: tehlové telo, veľké vráta, pás okien pod rímsou. Hala lodeníc je dlhšia, s rovnakým čítaním. Žeriav má kabínu a hák. Nádrž má pás pod horným okrajom.

![Sklad](report/d-sklad.png)

![Hala](report/d-hala.png)

![Žeriav](report/d-zeriav.png)

## Panel, hotel, colnica

Dlhý panelák, 14 × 60 × 31 m. Pás na každé podlažie, štyri vchody po 15 m. Hotel je doska 18 × 52 × 48 m, otočená dlhou stranou k moru. Colnica je úrad, veža je mimo nárožia, ciferník je svetlý štvorec bez ručičiek.

![Panelák](report/d-panel.png)

![Hotel](report/d-hotel.png)

![Colnica](report/d-colnica.png)

Banka, stredný dom, mlyn a klinika používajú rovnaké civilné okná. Sklenená doska v Nowe má betónové pásy na skle. Hangár má široké vráta. Maják je hranol so sklenenou lucernou a plochou čapicou. Tieto typy sú v súbore a vo dvore `sada` južne od mapy.

## Postavy

Sedem dospelých, spredu. Zľava: chodec, chodkyňa, robotník so žltou vestou a čapicou, policajt, predavač so zástera, vodič, chodec v kroku. Výška je 1,66 až 1,82 m. Policajt je mierne vyšší, aby sa na ulici čítal ako teplo štvrte, nie ako iný druh tela. Žiadne dieťa a žiadna tvár.

![Postavy](report/d-npc.png)

## Prostredie

Zľava: borovica z dvoch kužeľov, čln s kajutou, kamión s kolesami a kabínou, lampa, lavička, poller. Na skúšobnej ulici je chodník široký 2,2 m a lampy striedavo pri obrubníku. More, piesok, pole, lúka a les sú materiály terénu z hmoty, záber [report/01-mapa.png](report/01-mapa.png).

![Prostredie](report/d-prostredie.png)

## Ulica

Skúšobná Hlavná, x = 11 000 m, y = 8 200 až 8 600 m. Záber je znova z mesta, po tomto návrhu. Kamera je v úrovni očí. Ľavá strana je tehla, pravá omietka. Výklady a okná idú s ulicou. Chodník je svetlý, lampy stoja pri obrubníku, postavy sú na chodníku. Strechy blízkych domov sú nad záberom. Skúška rímsy drží aj s priečelím.

![Ulica po návrhu](report/03-ulica.png)

## Súbory pre značku

- [bliansk-hmota.blend](bliansk-hmota.blend)
- [design_meshes.py](design_meshes.py) — priečelia, postavy, rekvizity
- [build_massing.py](build_massing.py) — mesto, ktoré ich rozmiestni
- [region_data.py](region_data.py) — živé súradnice, 20 × 16 km
- tento text a PNG v `report/d-*.png`

Značka, o ktorú Ondrej požiadal, je `Błiańsk v-01`.
