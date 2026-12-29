# Błiańsk 72 • chodci a hliadka
Otvor game/project.godot v Godote 4.7 a spusti F5. Vyber Nová hra a klávesom H prejdi k domu. F8 prepne skupinu pre kontrolu. Pri bežnej hre sa skupina zmení až po návšteve ulice do 60 m od jej stredu a následnom vzdialení nad 155 m. Voľba sa po reštarte neukladá.

## Čo hra načíta
V roster.json je 210 záznamov z mesto/NPC.csv. Naraz sa používa 12 animovaných civilných modelov a hliadka so Stride29. Dve susedné skupiny zdieľajú časť obsadenia. Mení sa identita, odtieň obleku a proporcie civilistov. Policajt používa pôvodnú veľkosť. Katalóg nie je 210 samostatných tiel ani 210 rôznych chôdzí. Oblasť, povolanie a odporúčaná výbava sú údaje, nie naprogramované správanie.

## Obraz
Oči majú nepriehľadný materiál, vrstvy dúhovky a zreničky. Nové prilby sú viazané priamo na hlavu. Výbava používa kostru namiesto samostatných transformácií. Pri NPC_001 a NPC_005 batoh dočasne zastupuje príručnú tašku a zápisník. NPC_006 má voľné ruky, NPC_003 prilbu bez slúchadiel. Pôvodný zoznam zostal zachovaný. Na niektorých ramenách sa ešte popruhy zanárajú do látky. Lesklé miesta na tmavých oblekoch, poloha prstov a presný kontakt obuvi pri otočkách ostávajú na doladenie.

## Kontrola
- Blender 5.3.1 kontroloval 12 kostier a 12 slučiek v rozsahu 1–25. check_export načítal 12 GLB a Stride. Pretrvávajú upozornenia o asymetrii váh.
- Krivka kroku vychádza z pohybu členkov v 24 intervaloch a rovnomernej zložky, ktorá bráni prudkým zmenám tempa. Test curve.py porovnáva súčet absolútnych odchýlok dopredného pohybu členkov pri predpokladanej opore jednej nohy na polovicu cyklu. Je to pomocné meranie na rovnej ploche, nemeria skutočný sklz podrážky pri otáčaní.
- Z game spusti godot --headless --path . --script proof66.gd pre 30 skupín. proof49.gd skúša vyhýbanie, proof58.gd spoj animácie a zastavovanie, proof56.gd regresie rozhrania a vozidla. Na testy použi čistý profil.

## Zmeny v etape 72
Stride a Extra majú novú geometriu očí a spoločné UV pre ľavé a pravé oko na každej tvári. Dúhovka je súčasťou jednej nepriehľadnej textúry. Pri pečení samostatných textúr treba UV rozdeliť. Vlasy hliadky sú skrátené pod šiltom. Zmeny nemenia animácie ani identitu hráča. Menu pri odchode zastaví zvuk a počká na spracovanie zvuku. Test proof72.gd simuluje ukončenie počas krátkeho tónu.
