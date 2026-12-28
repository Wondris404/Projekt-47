# Błiańsk – Zdrojové fotorealistické 2K/4K PBR 3D modely zbraní

Tento priečinok obsahuje **75 overených fotorealistických 2K/4K PBR 3D modelov** (CC0 1.0 / CC-BY 4.0) pripravených na integráciu do hry Błiańsk (nahradenie procedurálnych rekvizít `SM_Kit00`–`SM_Kit79` z etapy 46).

## Štruktúra
- `fc-weapons/` — 32× `.glb` (2K/4K PBR, mierka v metroch, origin v rukoväti; AK-47, AK-12, Viťaz, VSS Vintorez, Saiga-12K, PKP Pečeneg, CZ BREN 2, DVL-10, RPG-7 + PG-7V, policajné/pobaltské zbrane a granáty).
- `boqsc-cc0/` — 32× `.glb` (CC0 1.0; `guns/` vrátane Makarova PM, AK-47, Suomi KP, Molotova, míny TM a granátov; `melee/` vrátane obušku, páčidla, sekery, kladiva, rýľa a nožov).
- `polyhaven-cc0/` — 11× 2K PBR `.gltf` (CC0 1.0; fotogrametrické/AAA zbrane a nástroje zblízka).
- `CREDITS_WEAPONS.md` — kompletná evidencia licencií a autorov.
- `katalog-80-zbrani-realisticke-pbr.json` / `.md` — mapovanie 80 slotov `SM_Kit00`–`SM_Kit79` (41 priamo lokálne + 80 overených Sketchfab PBR referencií).

## Poznámky k integrácii (Blender / Godot 4.7)
- Priečinok obsahuje `.gdignore`, aby hromadný editor import surových zdrojových modelov nespomalil otvorenie `project.godot` (samotná hra načítava optimalizovaný `Kit.glb` cez `GLTFDocument`). Pri priamom importe do Godot editora stačí `.gdignore` odstrániť.
- Pri normalizácii v Blenderi:
  - `fc-weapons/`: skontrolovať a mierne stmaviť Albedo / upraviť Roughness čiernenej ocele (0.35–0.55), aby pod denným svetlom nepôsobila striebristo.
  - `polyhaven-cc0/service_pistol/`: v scéne sú 2 varianty pištole vedľa seba — ponechať len jeden.
  - `boqsc-cc0/guns/Makarov.glb`: zasunúť oddelený zásobník do rukoväti.
  - Cieľ pre `LOD0`: 10 000 – 25 000 tris, `LOD1`: ~4 000 tris, mierka 1 m, origin v rukoväti, hlaveň pozdĺž hernej osi.
