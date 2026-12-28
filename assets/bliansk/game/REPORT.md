# Błiańsk 46 • Hlavná ulica

Blender 5.3.1 a Godot 4.7. Základom je etapa 45. V tomto kroku sa rozšíril úsek pri dome 24. Súvislá hraná trasa ostáva dlhá 21,949 km jedným smerom.

## Výbava
Každá z ôsmich pracovných kategórií má desať pomenovaných variantov. Zblízka, pištole, samopaly, karabíny, brokovnice, presné pušky, ťažké a vrhacie rekvizity. Ide o pôvodné vizuálne modely bez streľby či poškodenia. V rámci jednej série využívajú spoločný základ s variáciami siluety, detailov a materiálov. Ikony v kolese sú bočné priemety geometrie z Blenderu.

Kit.glb obsahuje 80 sietí s 117 980 trojuholníkmi a 10 materiálmi. Kontrola qa_check aj spätný import check_export --require-pass prešli. Upozornenia zahŕňajú prekrývajúce sa UV pri jednofarebných materiáloch, vnútorné plochy a n-uholníky. Pred pečením textúr treba UV rozložiť. Automatický review_shots nemal EGL, vizuálna kontrola použila Cycles a Godot cez OpenGL.

Godot prešiel všetkých 80 výberov, jeden viditeľný model naraz, prázdne ruky a obnovenie z pozície. Pri kroku sa mení švih paží a sklon výbavy, po zastavení ostáva drobný pohyb. Poloha sleduje pravú dlaň. Individuálne uchopenie prstami a druhou rukou nie je hotové.

## Okolie
Na oboch stranách ulice je 18 nových obojstranných štítov a ríms. Shopfronts.glb má 54 sietí a 13 968 trojuholníkov. Spätný import s UV a materiálmi prešiel. Štíty nerozširujú prístupné interiéry. Šesť existujúcich modelov áut je zaparkovaných s kolíziami, ručne sa ovláda hliadkové SUV. Šesť nových chodcov používa spoločnú kostru, lokálne trasy, rozdielne proporcie a farby. Nie sú to šiesti noví ľudia z katalógu. Ostatné štvrte a plné osadenie 210 NPC zostávajú otvorené.

## Regresie
Test mapy prešiel štyrikrát po 74 815 vzoriek a 85 kontrol prepínania detailu. Prešli aj testy dverí, schodov, svetla, uloženia, nákupu, chôdze, jazdy, zablokovaného výstupu a návratu z bytu. Niektoré testy stále hlásia dve neuvoľnené inštancie pri ukončení. Snímky sú zo softvérového vykresľovania. Výkon na hernom GPU zostáva neoverený.
