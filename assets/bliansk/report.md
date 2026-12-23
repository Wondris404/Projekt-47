# Błiańsk v-01 — prvé priečelia

Živá hmota má jedno priečelie na typ. Je v [dizajn.md](dizajn.md) a v `bliansk-hmota.blend`, 72 958 položení. Tento text je skoršia skúšobná ulica v `bliansk-navrh.blend`: osem tehlových čiel a štyri omietky na 48 domoch.

Pre Ondreja. John, na Kiminej hmote 20 × 16 km. Blender 4.5.17, Cycles na CPU, 12 vzoriek na ulici a osmičke čiel, 8 vzoriek na opravených záberoch. Metre. Začiatok juhozápad, +x východ, +y sever, more na nule.

Unikátne priečelie na každú adresu sa do jedného súboru nezmestí. Jeden objekt na dom render už raz zhodil. Na skúšobnej ulici preto ostáva osem opakujúcich sa čiel, v mestskej hmote jedno zdieľané priečelie na typ.

## Čo je zamknuté

Skúšobná Hlavná ostáva tam, kde prešla skúška rímsy. Os x = 11 000 m, domy od y = 8 210 m po y = 8 578 m, krok 16 m, spolu 48 domov. Vozovka 12 m, chodník 2,2 m mimo nej. Západné čelo je na x = 10 991,8 m, východné na x = 11 008,2 m.

Mestský dom je 16 × 14 m, stena 17,4 m. Prízemie 4,2 m, nad ním štyri podlažia po 3,1 m, rímsa 0,8 m. Dvere 0,9 × 2,1 m. Sedlová strecha je nad stenou, v zábere z očí nie je. To je tá istá skúška ako pri hline.

Západ je osem tehlových čiel, opakujú sa. Líšia sa počtom okien, polohou dverí, jednou červenou strechou, roletou, výkladom, pilastrami, omietkovou záplatou a zuborezom. Východ sú štyri omietky, jedna so zelenkastou stenou, jedna s tehlovým prízemím.

Postava má 1,75 m. Na zábere dverí je dvere vyššie než hlava. Štyri siluety: kabát, dlhší kabát, montérka s čapicou, polícia s pruhom. Nie sú vykostnené. Chodia až v Godote.

## Súbory

- `bliansk-hmota.blend` — región, 72 958 položení, jedno zdieľané priečelie na typ. Stavia ho `build_massing.py` a `design_meshes.py`.
- `bliansk-navrh.blend` — skúšobná ulica s ôsmimi tehlovými čelami a jedna sada každého typu.
- `dress_street.py`, `reshoot.py` — z čoho sa tá skúšobná sada znova postaví.
- `region_data.py` — živé súradnice, 20 × 16 km. `districts.json` je starý rám 8 × 8 km.

Godot tento priečinok neimportuje. Je v ňom `.gdignore`. Značka `Błiańsk v-01` je značka v gite. Nie je to vydanie na GitHub Releases, inštalátor hry ju nestiahne.

## Zábery

Plán regiónu. Kľúč k hline, nie k priečeliam. Súš 227 km².

![Plán, 20 × 16 km](report/00-plan.png)

Hlavná z výšky očí. Kamera (11 000, 8 346,8, 6,7), pozerá na sever, ohnisko 32 mm. Rímsa blízkeho domu je nad záberom. Vľavo tehla, vpravo omietka. Lampy, kamión, tri postavy.

![Hlavná, priečelie](report/11-ulica.png)

Dvere a dve postavy. Dvere sú 2,1 m, postava 1,75 m.

![Dvere](report/12-dvere.png)

Osem tehlových čiel. Jedna strecha je červená, jedna stena má omietkovú záplatu.

![Osem tehlových čiel](report/13-tehla.png)

Panelák 14 × 60 × 31 m, balkón na každom podlaží od prvého, vchody po 15 m. Za ním hotel s oknami a silo.

![Panelák](report/14-panel.png)

Hotel, colnica s hodinami a plochým koncom veže, silo, žeriav, vila s múrom, chata, borovice.

![Orientačné body](report/15-orientacia.png)

Mlyn, nádrž, žeriav, sklad, dlhá hala, v pozadí klinika s krížom.

![Priemysel a mlyn](report/16-priemysel.png)

Štyri siluety pri dverách. Lavica vpravo. Električka je v súbore, v tomto zábere ju zakrýva rad.

![Postavy](report/18-npc.png)

V sade sú ešte úzky dom, vyšší dom, sklenená doska, hangár, tržnica, kiosk, maják a čln. Záber, ktorý ich mal vziať zhora, spadol na strechu jednej haly, preto ho sem nedávam.

## Čo zámerne nerobím

Štyri tisíc deväťsto päťdesiatdeväť tehlových domov nesie jedno spoločné priečelie, nie osem variantov a nie kresbu adresy. Osem variantov ostáva na 48 domoch v `bliansk-navrh.blend`. Jeden blend nie je bežiaca mapa.

Postavy sú prvý obrys. Nemajú chôdzu ani tvár.

Čierny trh ostáva jedna komodita viazaná na cenu chémie a na objem prístavu. Teplo sa neskôr ukáže na roletách a na polícii. Výrobný postup do modelu nepatrí.

## Ďalší krok

Jedna ulica Starého mesta, jeden panelák a jeden žeriav idú ako glTF do Godotu. Skúška je, či sa po chodníku dá prejsť a či účet osoby z Projektu-47 vie tomu domu povedať, komu patrí. Hodiny mapy idú ďalej. Peňaženka osoby a rozpočet štátu ostávajú dva účty.
