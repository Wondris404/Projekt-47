"""Błiańsk region, metres. Origin southwest, +x east, +y north, sea level 0.

Five times the previous land area. Door height stays 2.1 m.
Previous land was 43.5 km² on an 8×8 km map. This frame is 20×16 km.
"""

WORLD = (20000, 16000)
PREVIOUS_LAND_KM2 = 43.5

# Water bitten inland from the coast. The spit and its neck stay land.
BASIN = (6000, 4600, 9600, 7000)  # x0, y0, x1, y1
SPIT = (11000, 1700, 19200, 2500)
SPIT_NECK = (18200, 2400, 19400, 5000)
ISLAND = (17000, 780, 480)  # cx, cy, r

RIVER = [
    (4600, 16000),
    (4300, 14200),
    (4000, 12400),
    (4600, 10800),
    (5400, 9400),
    (6200, 8000),
    (7000, 6800),
    (7600, 5600),
]

# Order is priority when rects touch. Patterns tell the massing script what to repeat.
DISTRICTS = [
    {"id": "sieci", "name": "Sieci", "rect": (400, 5000, 2200, 6400), "pattern": "fishing",
     "role": "Rybárska dedina, člny, nízke domy."},
    {"id": "lodenice", "name": "Lodenice", "rect": (2500, 5000, 6000, 8000), "pattern": "shipyard",
     "role": "Haly, nádrže, žeriavy."},
    {"id": "pristav", "name": "Prístav", "rect": (6000, 7000, 9600, 8800), "pattern": "port",
     "role": "Mólo severne od bazéna, colnica, sklady."},
    {"id": "rybar", "name": "Rybár", "rect": (9800, 5200, 11600, 7200), "pattern": "market",
     "role": "Krátke bloky a trh."},
    {"id": "nabrezie", "name": "Nábrežie", "rect": (11600, 4900, 15400, 6800), "pattern": "promenade",
     "role": "Hotel, promenáda, mól."},
    {"id": "sosenki", "name": "Sosenki", "rect": (15600, 4900, 19000, 7000), "pattern": "resort",
     "role": "Borovice, nízke domy, pláž."},
    {"id": "stare", "name": "Staré mesto", "rect": (9800, 7400, 12600, 10000), "pattern": "old",
     "role": "Tehla, obchodné prízemie, skúšobná ulica."},
    {"id": "nowe", "name": "Nowe", "rect": (12600, 7400, 15800, 9800), "pattern": "new",
     "role": "Širšie ulice, stredné dosky, sklo."},
    {"id": "dolne", "name": "Sídlisko Dolné", "rect": (6800, 10000, 11400, 11800), "pattern": "panels_long",
     "role": "Dlhé panelové dosky."},
    {"id": "horne", "name": "Sídlisko Horné", "rect": (11600, 10200, 15400, 12200), "pattern": "panels_court",
     "role": "Dvory, vyššie bodové domy."},
    {"id": "vily", "name": "Vily", "rect": (16000, 7600, 19200, 11000), "pattern": "villas",
     "role": "Dom, múr, väčšie medzery."},
    {"id": "gorki", "name": "Górki", "rect": (2000, 10000, 5200, 12000), "pattern": "mill",
     "role": "Druhé mesto na rieke, tmavšie strechy, mlyn."},
    {"id": "okruh", "name": "Okruh", "rect": (400, 8200, 2200, 9800), "pattern": "logistics",
     "role": "Haly pri západnej ceste."},
    {"id": "klinika", "name": "Klinika", "rect": (6800, 12000, 10000, 14000), "pattern": "campus",
     "role": "Areál nemocnice, veľké nízke telesá."},
    {"id": "laki", "name": "Łąki", "rect": (6800, 14000, 10000, 15700), "pattern": "meadow",
     "role": "Lúky, takmer bez domov."},
    {"id": "pola", "name": "Pola", "rect": (400, 12800, 6600, 15700), "pattern": "fields",
     "role": "Polia a tri dediny."},
    {"id": "bor", "name": "Bór", "rect": (10000, 12400, 15600, 15700), "pattern": "forest",
     "role": "Les."},
    {"id": "wydmy", "name": "Wydmy", "rect": (16000, 11200, 19600, 12400), "pattern": "dunes",
     "role": "Riedke borovice za vilami."},
    {"id": "polana", "name": "Polana", "rect": (15800, 12600, 19600, 14800), "pattern": "airfield",
     "role": "Trávnaté letisko a hangáre."},
    {"id": "mierzeja", "name": "Mierzeja", "rect": (11000, 1700, 19200, 2500), "pattern": "spit",
     "role": "Kosa, jedna cesta, maják na konci."},
    {"id": "kepa", "name": "Kępa", "rect": (16520, 300, 17480, 1260), "pattern": "island",
     "role": "Ostrov, maják, štyri sklady."},
]

HAMLETS = [
    {"name": "Lipec", "xy": (1600, 14200)},
    {"name": "Olszyna", "xy": (3400, 15000)},
    {"name": "Brzeg", "xy": (5200, 13600)},
]

# Clear corridor for the scale-test street inside Staré mesto.
HERO = {
    "name": "Hlavná, skúška",
    "axis": "y",
    "x": 11000,
    "y0": 8200,
    "y1": 8600,
    "street_m": 12,
    "sidewalk_m": 2.2,
    "house_w": 16,
    "house_d": 14,
    "house_h": 17.4,
    "skip": (10820, 8050, 11180, 8750),
}

ROADS = [
    {"name": "Západný breh", "width": 40, "pts": [(1400, 5000), (1400, 14000)]},
    {"name": "Pobrežná západ", "width": 24, "pts": [(400, 5600), (5900, 5600)]},
    {"name": "Most bazéna", "width": 24, "pts": [(5900, 5200), (9700, 5200)]},
    {"name": "Pobrežná východ", "width": 24, "pts": [(9700, 5400), (19000, 5200)]},
    {"name": "Hlavná", "width": 24, "pts": [(11000, 5200), (11000, 12800)]},
    {"name": "Sever", "width": 40, "pts": [(1400, 12200), (17000, 12200)]},
    {"name": "Do Górki", "width": 24, "pts": [(3600, 7600), (3600, 12200)]},
    {"name": "Kosa", "width": 12, "pts": [(11400, 2100), (18800, 2100)]},
    {"name": "Krk kosy", "width": 12, "pts": [(18600, 2300), (18600, 5100)]},
]

# Masses. Heights are metres. The script builds these once and repeats them.
KIT = [
    {"id": "dom", "name": "Mestský dom", "w": 16, "d": 14, "h": 17.4, "roof": 3.2},
    {"id": "dom_nizky", "name": "Nižší dom", "w": 12, "d": 12, "h": 11.2, "roof": 2.6},
    {"id": "dom_uzky", "name": "Úzky dom", "w": 9, "d": 14, "h": 17.4, "roof": 3.0},
    {"id": "dom_vysoky", "name": "Vyšší dom", "w": 16, "d": 14, "h": 23.6, "roof": 2.4},
    {"id": "chata", "name": "Chata", "w": 8, "d": 10, "h": 5.6, "roof": 2.4},
    {"id": "vila", "name": "Vila", "w": 14, "d": 18, "h": 7.0, "roof": 2.2},
    {"id": "mlyn", "name": "Mlyn", "w": 20, "d": 36, "h": 14, "roof": 0},
    {"id": "sklad", "name": "Sklad", "w": 18, "d": 40, "h": 9, "roof": 0},
    {"id": "hala", "name": "Hala", "w": 36, "d": 110, "h": 12, "roof": 0},
    {"id": "logistika", "name": "Logistická hala", "w": 40, "d": 90, "h": 8, "roof": 0},
    {"id": "panel_dlhy", "name": "Dlhý panelák", "w": 14, "d": 60, "h": 31, "roof": 0},
    {"id": "panel_dvor", "name": "Panel dvora", "w": 12, "d": 36, "h": 25, "roof": 0},
    {"id": "panel_bod", "name": "Bodový dom", "w": 18, "d": 18, "h": 45, "roof": 0},
    {"id": "hotel", "name": "Hotel", "w": 18, "d": 52, "h": 48, "roof": 0},
    {"id": "sklo", "name": "Sklenená doska", "w": 22, "d": 36, "h": 36, "roof": 0},
    {"id": "stred", "name": "Stredný dom", "w": 20, "d": 28, "h": 22, "roof": 0},
    {"id": "banka", "name": "Banka", "w": 22, "d": 22, "h": 20.8, "roof": 0},
    {"id": "colnica", "name": "Colnica", "w": 22, "d": 28, "h": 12, "tower": 28},
    {"id": "klinika", "name": "Pavilón", "w": 24, "d": 60, "h": 16, "roof": 0},
    {"id": "hangar", "name": "Hangár", "w": 40, "d": 56, "h": 10, "roof": 0},
    {"id": "nadrz", "name": "Nádrž", "r": 12, "h": 14},
    {"id": "zeriav", "name": "Žeriav", "h": 32, "arm": 26},
    {"id": "majak", "name": "Maják", "r": 4.5, "h": 28},
    {"id": "borovica", "name": "Borovica", "r": 3.5, "h": 12},
    {"id": "cln", "name": "Čln", "w": 2.4, "d": 7, "h": 1.4},
    {"id": "kamion", "name": "Kamión", "w": 2.5, "d": 7.5, "h": 3.6},
    {"id": "clovek", "name": "Človek", "w": 0.5, "d": 0.5, "h": 1.75},
]
