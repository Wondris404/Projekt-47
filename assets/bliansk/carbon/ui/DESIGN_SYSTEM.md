# DESIGN SYSTEM — Błiańsk // Projekt-47 (GTA V × Cyberpunk 2077 „Optika Kiroshi“)

Tento dokument definuje vizuálne tokeny, typografickú a priestorovú ergonómiu a priame technické mapovanie offline prototypu (`carbon_bliansk_test/ui/index.html`) na uzly **`Control` / `Theme` / `StyleBoxFlat` / `ShaderMaterial`** v engine **Godot 4.7**.

---

## 1. Základné ergonomické pravidlá (Prísne herné UI — zákaz SaaS/Tailwind)

1. **Nulové zaoblenie (`corner_radius = 0`)**: Všetky panely majú ostré pravouhlé rohy alebo **45° zrezané črepy (`10 px` / `11 px` chamfer)** s `1 px` obrysovou linkou a `2–3 px` akcentnou chrbticou na strane kotvenia.
2. **Otvorený stred obrazovky (`> 82 %`, namerané `87–91 %`)**: HUD je ukotvený výhradne v 4 periférnych taktických zónach. Na ultra-wide monitoroch (`3440×1440`, 21:9) sa rohy HUD sťahujú o `6 %` šírky dovnútra bezpečnej zóny zorného poľa, aby hráč nemusel otáčať hlavou.
3. **Inline ikona + tabulárne číslo (`tabular-nums`)**: Prísny zákaz SaaS KPI kariet s nadpisom nad obrovským číslom. Každá metrika (`1 480,50 €`, `54 km/h`, `7,8 kn`, `1,507 m`) sa vykresľuje v jednom riadku s vlastnou `1,5 px` vektorovou SVG ikonou.
4. **Dvojitá prístupnosť (Farba + Tvar)**: Pri aktivácii režimov farbosleposti (*Deuteranopia / Protanopia / Tritanopia*) pribudnú k 3 barom pod minimapou geometrické znaky (`+` Zdravie, `▲` Ochrana/Výdrž, `◆` Stav), takže farba nikdy nie je jediným nositeľom významu.

---

## 2. Tabuľka farebných a rozmerových tokenov (Dve prepínateľné témy)

| Sémantický token | CSS premenná | Téma 1: `Błiańsk / GTA-Baltic` | Téma 2: `Kiroshi / CP77` | Účel v hre |
|---|---|---|---|---|
| `bg.void` | `--bg-void` | `#0D0F12` | `#07090D` | Hlboký podklad mimo mapy / loading |
| `bg.panel` | `--bg-panel` | `#111316` (`alpha 0.88`) | `#0C0F14` (`alpha 0.88`) | Hlavný podklad HUD črepov |
| `bg.elevated` | `--bg-elevated` | `#191C21` (`alpha 0.93`) | `#2B3442` / `#1B222D` | Interaktívne tlačidlá, aktívne záložky |
| `accent.primary` | `--accent-primary` | `#D48942` *(Sodíková lampa)* | `#FCEE0A` *(CP77 žltá)* | Primárny fokus, aktívne záložky, otáčky |
| `accent.surface` | `--accent-brick` | `#6B443C` *(Tehla S1)* | `#2B3442` *(Kiroshi oceľ)* | Sekundárny rámec sektorov a blokov |
| `accent.danger` | `--accent-danger` | `#8A3A32` / `#B5453A` | `#FF2A55` *(Kiroshi Red)* | Zdravie, výstraha mosta `1,507 m`, teplo |
| `accent.info` | `--accent-info` | `#6F94AD` *(Baltská oceľ)* | `#00F0FF` *(Optic Cyan)* | GPS trasa, Výdrž/Ochrana, skener `[V]` |
| `accent.money` | `--accent-plaster` | `#D9C6A6` *(Omietka)* | `#EAEFF5` *(Ice White)* | Stav peňaženky `EUR (€)` |
| `accent.positive` | `--accent-plaster-g`| `#C3C9AD` *(Zelenkavá omietka)* | `#00F0FF` | Prírastok `+€`, validácia `< 8 192 m` |
| `border.hairline` | `--line-mid` | `rgba(217,198,166, 0.32)` (`1 px`)| `rgba(0,240,255, 0.42)` (`1 px`)| Ostré 1 px hrany črepov |
| `chamfer.size` | — | `10 px` (`8 px` tlačidlá) | `10 px` (`8 px` tlačidlá) | 45° zrezanie rohu (`clip-path` / shader) |
| `ui.scale` | `--ui-scale` | `0.80` – `1.50` (`predvolené 1.0`) | `0.80` – `1.50` | Globálne škálovanie `Window.content_scale_factor` |

---

## 3. Mapovanie komponentov na Godot 4.7 (`Control` / `Theme` / `mouse_filter`)

| UI prvok v prototype | Godot 4.7 Strom uzlov (`Control`) | Vzhľad (`Theme` / `StyleBoxFlat` / Shader) | `mouse_filter` & Kotvenie (`Anchors`) |
|---|---|---|---|
| **Koreň HUD vrstvy** (`#hud-layer`) | `CanvasLayer (layer=10)` → `Control ("HUDRoot")` | `anchors_preset = PRESET_FULL_RECT`; mierka cez `get_window().content_scale_factor` (`0.8–1.5`) | `MOUSE_FILTER_IGNORE` (nesmie blokovať `SpringArm3D` myš!) |
| **Kontextové výzvy vľavo hore** (`#hud-prompts`) | `VBoxContainer` → `HBoxContainer` (`KeyGlyph` + `Label` + `MetaLabel`) | `StyleBoxFlat`: `bg_color = #111316E0`, `border_width_left = 2`, `border_color = accent.primary`, 45° roh cez `CanvasItem` clip shader | `MOUSE_FILTER_IGNORE` v hre (`STOP` len pri dotykovom/debug kliknutí); `PRESET_TOP_LEFT` |
| **Minimapa + 3 GTA V bary** (`#hud-bottomleft`) | `VBoxContainer` → `SubViewportContainer` (`SubViewport` ortografická/šikmá kamera) + `HBoxContainer` (`3× ProgressBar`, pomer šírok `2 : 1 : 1`) | `ProgressBar`: `theme_override_styles/background` + `fill` (`StyleBoxFlat`, `corner_radius_* = 0`, výška `8 px`, medzera `3 px`) | `MOUSE_FILTER_IGNORE`; `PRESET_BOTTOM_LEFT` (`margin 18 px`, pri `21:9` `6 %` šírky) |
| **Feed notifikácií nad minimapou** (`#hud-feed`) | `VBoxContainer` (`alignment = ALIGN_END`, max 2 položky, `Tween` fade-out) | `StyleBoxFlat` s ľavou `2 px` linkou `accent.info` | `MOUSE_FILTER_IGNORE` |
| **Peňaženka `€` + Polícia + Quest Tracker** (`#hud-topright`) | `VBoxContainer` → `HBoxContainer` (`HeatPips` + `EuroPanel`) + `PanelContainer ("QuestTracker")` | `Label` s `FontVariation` (`opentype_features = { "tnum": 1 }` pre tabulárne číslice `€`); animácia `+/- €` cez `Tween` na `modulate.a` a `position.y` | `MOUSE_FILTER_IGNORE`; `PRESET_TOP_RIGHT` |
| **Optický skener `[V]`** (`#scanner-layer`) | `Control ("ScannerOverlay")` + pool `Control ("ReticleWidget")` | Pozícia v 2D rátaná každý snímok cez `Camera3D.unproject_position(target_world_pos)` + test `is_position_behind()` | `MOUSE_FILTER_PASS` / `IGNORE` |
| **Radiálne koleso `[Tab]`** (`#radial-overlay`) | `Control ("RadialWheel")` + 8× `TextureButton` / vlastný `_draw()` osemuholník | Pri otvorení `Input.mouse_mode = MOUSE_MODE_VISIBLE`, spomalenie času `Engine.time_scale = 0.25` | `MOUSE_FILTER_STOP`; zachytáva čísla `1–8` a vektor myši/analógu |
| **Pauza menu + Taktická mapa `20×16 km`** (`#screen-pause`) | `CanvasLayer (layer=30, process_mode=PROCESS_MODE_ALWAYS)` → `VBoxContainer` (`TabBar` + `TabContainer`) | Mapa kreslená v `Control._draw()` alebo `SubViewport`; klik prepočítava `world_xy` na lokálne súradnice voči `floating_origin_shift = Vector3(12250, 0, 5200)` | `MOUSE_FILTER_STOP` (plné prevzatie fokusu a Gamepad `ui_left`/`ui_right`) |
| **Výsuvný telefón `[P]`** (`#utility-phone`) | `PanelContainer` ukotvený `PRESET_BOTTOM_RIGHT` | `Tween` na `position.y` (pri `reduced_motion == true` okamžitý skok `duration = 0.0`) | `MOUSE_FILTER_STOP` len na ploche telefónu |

---

## 4. Pokrytie 8 povinných stavov prvkov

Každý interaktívny prvok (`Button`, slot inventára, položka obchodu, záznam uloženia) má definovaných všetkých 8 stavov:
- **`normal`**: `bg.elevated`, `1 px` linka `--line-mid`, čistý kontrast textu `>= 7.5 : 1`.
- **`hover`**: prechod na `--bg-hover` + zvýraznenie obrysu na `accent.primary`.
- **`active`**: plná výplň `accent.primary` s inverzným tmavým textom `--text-inverse`.
- **`focus`**: `2 px` vonkajší obrys `accent.info` (`StyleBoxFlat.expand_margin = 2`) pre klávesnicu a gamepad.
- **`disabled`**: `opacity 0.38`, prerušovaný `1 px` rámik, blokovaný vstup.
- **`empty`**: prerušovaný obrys na tmavom slote (`Voľný slot` / `Prázdna kategória`), neutrálny tlmený opis.
- **`loading`**: aktívny indikátor streamovania blokov (`Načítavam bloky 10/319...`) vo farbe `accent.info`.
- **`error`**: karmínový podklad `rgba(138,58,50,0.24)` + obrys `accent.danger` + konkrétny chybový kód (`CHYBA E-47: CRC` alebo `Chýba €`).
