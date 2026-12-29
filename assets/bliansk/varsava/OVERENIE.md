# Błiańsk • kontrola archívu a opravy 71–72

## Rozsah
Inventúra revizia pred etapou 71 eviduje 7 701 súborov GLB vrátane kópií. Medzi 635 unikátnymi súbormi nebola chyba hlavičky, dĺžky binárneho bloku, kontrolovaných rozsahov ani odkazov animačných kanálov. Ide o základnú dátovú kontrolu. 169 zdrojov Blenderu a 477 skriptov GDScript je zaevidovaných. Nie každý zdroj bol individuálne otvorený a odohraný. Kontrola obrázkov prešla 1 949 súborov PNG a JPG. Zo 76 videí bolo 41 obsahovo rozdielnych a všetkých 41 sa podarilo dekódovať cez FFmpeg.

- [Inventár](inventory.csv) a [prehľad etáp](index.jpg)
- [Staršie neúspešné kontroly](history.json) obsahujú 51 zápisov vrátane opakovaných nálezov zo starších verzií. Počet neznamená 51 rôznych chýb v aktuálnej hre.
- [Kontrola médií](media.log)

## Varšava 71
Na otcovom modeli sú upravené vlasy a čiapka. Na matkinom modeli sa mení rozloženie vplyvu kostí na zadný lem sukne. Po spätnom importe GLB do Blenderu test kontroloval vybranú časť látky pri páde, behu a čakaní. V 73 + 41 + 181 vzorkách nezistil prienik. Ostrý záhyb pri páde je ešte trochu viditeľný. Výsledok sa nevzťahuje na celý oblek a všetky možné pózy.
- [Záhyb pred](../70/shots/rear16.png) a [po úprave](shots/rear16.png)
- [Otec](shots/face0.png) a [záznam kontroly pohybu](reimport.log)
- [Kontrola po rozbalení](pack.log) pokrýva 56 hlavných bodov a päť doplnkových testov. V Godote 4.7 otvor game/project.godot a spusti F5. Scéna obsahuje nálet, krik a záblesky. F tlmí záblesky.

## Błiańsk 72
Herná vetva nadväzuje na 66. Nové oči má policajt aj obaja obyvatelia pri kaviarni. Každé oko má súvislý povrch a textúrovanú dúhovku. Vlasy policajta sú skrátené pod čiapkou. Zábery porovnávajú tie isté modely pri rovnakom skúšobnom svetle. Geometria vlasov, oblekov, zubov a topánok dostala lokálne korekcie v miestach nálezov. Opravená je aj nulová plocha UV na kostýme. Automatická kontrola zahŕňa telá, odev a vlasy pomenované _Body, vynecháva samostatné rekvizity a okolie. Oči zámerne zdieľajú textúru. Zostávajú varovania o UV a duplicitných vrcholoch.
- [Godot pred a po](../72/porovnanie.jpg), [postava hliadky](../72/Stride-qa.json), [dve postavy pri kaviarni](../72/Extra-qa.json)
- [Export Stride](../72/Stride.glb-export.json) a [export Extra](../72/Extra.glb-export.json)
- Menu pri odchode zastaví prehrávanie a počká na spracovanie zvuku. Testy Godotu používajú zvukový ovládač Dummy. Odozvu na fyzickej zvukovej karte treba ešte vyskúšať.
- [Krok a zastavenie](../72/test58.log), [vyhýbanie](../72/test49.log), [uloženie a auto](../72/test56.log), [katalóg](../72/test66.log), [rýchly odchod](../72/test72.log)

210 identít naďalej využíva zdieľané telá. Zábery sú z Godotu 4.7 cez softvérové OpenGL. Nepredstavujú meranie výkonu GPU. Obe etapy majú samostatný projekt. Otvorená ostáva ručná kontrola zvyšných historických scén a výstroja počas pohybu, najmä sklz pri otáčaní.
