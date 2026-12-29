# Varšava • 25. september 1939
Fiktívna rodinná scéna, nočné ladenie so zatemnením je výtvarná voľba. Scéna obsahuje nálety, prudké záblesky, krik a úmrtie rodiny. F zníži záblesky už pred štartom.

V Godote 4.7 spusti game/project.godot (F6 nie je potrebné, použi F5). Enter začne scénu. Po otočení drž W. Na ulici S cúva, A/D mení smer pri pohybe. Rozhliadanie myšou, prípadne obe páčky ovládača na ulici. Esc pozastaví hru, Enter alebo Esc vráti do hry a Q v pauze skončí bez uloženia. Po titulku Enter zopakuje úvod.

## Čo sa zmenilo oproti etape 54

- Schodisko spojilo byt s ulicou. Členovia rodiny sa obracajú postupne. Po prechode von sa byt skryje. Úsek má 384 m a deväť bariér. Tri sa dajú obísť z oboch strán. Je to stále jedna os ulice s opakovanými domami.
- Stabilné priradenie domu ku konkrétnemu miestu. Pri prekročení 16 m zdieľa susedná zostava 18 z 20 fasád. Zrážky sa riešia výpočtom pôdorysov v krokoch do 25 ms. Výbuchy dočasne zastavia pohyb, trosky nemajú simuláciu fyziky.
- Zatienené okno, slabšie svetlo, klobúky rodičov, zvuk motora vytvorený syntézou, dvojmotorové lietadlo, mäkké prieniky ohňa cez hĺbkovú mapu. Odev vychádza z existujúcich postáv. Nejde o presnú rekonštrukciu dobovej garderóby či konkrétnej ulice.
- Tri samostatné pózy civilistov na ulici. Rodina používa vlastné animácie pádu na pôvodných kostrách.
- Testy v priečinku game spusti príkazmi `godot --headless --path . --script verify.gd` a `godot --headless --path . -- sim`. Druhý test automaticky nastavuje bočnú polohu. Čas závisí od zábleskov.
- Overené 40/40 a prechod po 384 m za 189,3 s plus 16 s záveru. Snímky cez Mesa llvmpipe, pomery 16:9, 16:10 a 3440 × 1440. Test používa náhradný zvukový ovládač. Fyzický gamepad a hlasitosť na reproduktoroch neboli overené.
- SM_Rubble a SM_Shards majú minimum z = 0 a UV po plochách. Kontrola samostatných kusov hlási oddelené ostrovčeky, s podkladovou rovinou obe kontroly prešli. Rovina je len v StreetContact.blend. Bombardér má po oprave normál úspešné QA s upozorneniami na vnútorné plochy a duplicitné vrcholy.

## Etapa 59
Kód v game/main.gd viaže fázu kroku na polohu každého člena rodiny. Na schodoch jeden krok zaberie dva stupne. Na rovine zodpovedá dĺžka cyklu nameranému pohybu členka. Korekcia sa uvoľní počas švihu. Zmizol spätný posun pri odchode z izby. Modely a animácie GLB ostali z etapy 57.

V priečinku game spusti aj godot --headless --path . --script contact.gd. Ide o 900 vzoriek členkov v opornej fáze na priamej dráhe. Porovnanie počíta pôvodnú dĺžku kroku z etapy 57 pri rovnakých fázach. Pozdĺžny posun bol pod 1 mm, zvislý pod 3 mm. Test nepokrýva podrážku, bočné zatáčanie ani prestup cez hranu schodu. Treba ešte preveriť tieto miesta, dopracovať pád rodiny, bočné ulice a dobový odev. Audit zostáva otvorený.

## Etapa 60 • pád rodiny
Nadväzuje na 59. Blender 5.3.1 vytvoril pre otca, mamu a brata samostatné animácie Fall od snímky 1 po 37 pri 30 fps. Godot 4.7 prehráva klip na tej istej kostre, ktorá bežala ulicou. Každá postava má iný čas reakcie. Záblesk doznieva skôr. Testovací režim aktualizuje efekty a pohyb v rovnakom časovom kroku.

V game spusti aj godot --headless --path . --script fall_test.gd. Test sleduje hlavu, panvu, obe ruky a chodidlá pri dobehu a počas 37 vzoriek pádu. Test contact.gd kontroluje opornú fázu behu. Geometria modelov, ich rozmery a textúry vychádzajú z predchádzajúcich etáp. Otvorené sú dobové oblečenie, bočné ulice, podrážky pri zatáčaní a zvukové licencie. Odozvu skutočného gamepadu ani prehrávanie na reproduktoroch som netestovala.

## Etapa 61 • zápästia a koľajnice
Hra používa tri nové verzie klipu Fall. Pri dopade sa lakte ohnú do strán a prsty smerujú dopredu. Štyri koľajnice majú hornú hranu 1 mm nad dlažbou. Test fall_test.gd kontroluje aj koncovú polohu zápästí a prstov a výšku koľajníc. Výsledky platia pre prehrávanú animáciu na konci trasy. Hra nesimuluje fyziku nárazu. Na snímkach sú obete náletu.

V credits.txt je doplnený zdroj a odtlačok zvuku krokov. Ostatné otvorené zvukové nálezy z auditu zostávajú v riešení.

## Etapa 62 • zvuk náletu
V tejto verzii sa používajú tri nové nahrávky CC0. Zdroje, úpravy a kontrolné súčty sú v game/credits.txt. Ide o zvukovú dramatizáciu, presný vek hlasu a historickú zhodu sirény nemožno potvrdiť. Nálet obsahuje krik, prudké záblesky a smrť rodiny. F znižuje záblesky. Pred spustením stíš hlasitosť.

Režim film je samostatný zostrih behu po ulici a záveru. Skracuje cestu na 12 sekúnd, bežnú hru spustíš cez F5. Hlavná scéna má naďalej 384 m. Kontroly spusti v priečinku game pomocou godot --headless --path . --script verify.gd a rovnako pre contact.gd a fall_test.gd.

## Etapa 63 • beh v zákrutách
Na ulici sa poloha tela riadi kontaktným bodom obuvi pri došľape. Kontrolu spustíš v priečinku game cez godot --headless --path . --script turn.gd. Tabuľku plants.gd treba po výmene obuvi, mierky alebo animácie Run prepočítať skriptom bake.gd z autorskej etapy 63.

## Etapa 64 • dve bočné ulice
Pri 96 m sa otvára ulica doprava a pri 272 m doľava. Obe sú zavalené. Ak vojdeš do odbočky, drž W a smer späť ku koľajniciam. Rodina obchádza prekážky po hlavnej ulici. Pribudli testy oboch vstupov, návratu, obrubníkov a stability domov vo verify.gd.

## Etapa 65 • civilné oblečenie rodiny
Matka má šatku cez plecia so sponou a opasok. Otec má skladaný golier a dvojradovú vestu. Vrstvy využívajú pôvodné kostry a animácie. Ide o autorskú štylizáciu civilného odevu, nie o kópiu doložených šiat konkrétnej rodiny.

Pri spätnom pohľade z ulice vidno okolo schodiska ostenie, okná, parapety a rímsy. Táto zadná fasáda je kulisa.

## Etapa 67 • zastavenie rodiny
Postavy majú trojsekundový cyklus dýchania a rozhliadania s rôznym časovaním. Otcove gombíky sú na pôvodnom saku a kopírujú jeho pohyb. Samostatnú pevnú vestu z verzie 65 nahrádza dvojradové zapínanie.

## Etapa 68 • ruky pri rozbehu a zastavení
Nábeh pohybu trvá 0,20 s, návrat 0,28 s. Pri zastavení zvuk krokov prestane hneď. Test arms_test.gd kontroluje aj zastavenie pri sutinách a omráčení, opätovné vykročenie počas návratu a polohu vrcholov oboch rúk pod obrazom.

## Etapa 69 • tváre rodičov a sukňa pri behu
Obaja rodičia majú doplnené dúhovky a zrenice. Otcovi odkryli oči vlasy upravené nad čelom, kravata má bordový materiál. Mama má vyššie posadený klobúk, pančuchy a upravený lem sukne. Počas pádu ešte dochádza k prienikom látky s nohou v snímkach 11 až 18.

## Etapa 70 • zadný lem
Na oboch stranách zadného lemu pribudlo až 4 cm priestoru pre ohnuté kolená. Problém opísaný v etape 69 sa už pri kontrole 37 snímok pádu v zdrojovom modeli neprejavil. Postavy a ich kostry zostávajú v pôvodnej mierke.

## Etapa 71
Zmeny oproti 70 sa týkajú vlasov a čiapky otca a rozloženia váh spodného zadného lemu sukne pri páde. Pôvodný priebeh príbehu zostal zachovaný.
