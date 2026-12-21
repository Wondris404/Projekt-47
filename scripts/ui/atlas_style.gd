extends RefCounted
## Atlas-only cartographic presentation. Uses no simulation state or RNG.
const BORDER := Color("212c32")
const BORDER_LIGHT := Color("efe3c1", 0.48)
const SELECTED := Color("ffe39a")
const HOVER := Color("eee2bf")
const LABEL := Color("fff1cd")
const LABEL_SHADOW := Color("20282c", 0.85)
# Fixed inks chosen using shared Natural Earth vertices, with no simulation RNG.
const PALETTE := [Color("628e83"), Color("c38a73"), Color("788fba"), Color("bba163"), Color("916d82"), Color("99aa79"), Color("6097a4"), Color("b87e89"), Color("958865"), Color("817da1"), Color("c8aa8a"), Color("608279")]
const COUNTRY_INK := {
	"AE": 8, "AF": 8, "AL": 3, "AM": 0, "AO": 1, "AR": 4, "AT": 0, "AU": 1,
	"AZ": 8, "BA": 8, "BD": 4, "BE": 11, "BF": 2, "BG": 2, "BI": 2, "BJ": 11,
	"BN": 1, "BO": 10, "BR": 0, "BS": 9, "BT": 6, "BW": 1, "BY": 4, "BZ": 4,
	"CA": 3, "CD": 11, "CF": 7, "CG": 5, "CH": 5, "CI": 1, "CL": 6, "CM": 6,
	"CN": 3, "CO": 10, "CR": 10, "CU": 9, "CY": 9, "CZ": 4, "DE": 2, "DJ": 0,
	"DK": 3, "DO": 9, "DZ": 5, "EC": 2, "EE": 11, "EG": 10, "ER": 3, "ES": 6,
	"ET": 9, "FI": 10, "FJ": 0, "FR": 1, "GA": 4, "GB": 6, "GE": 10, "GH": 11,
	"GM": 6, "GN": 2, "GQ": 10, "GR": 7, "GT": 6, "GW": 4, "GY": 10, "HN": 1,
	"HR": 11, "HT": 3, "HU": 2, "ID": 3, "IE": 7, "IL": 8, "IN": 1, "IQ": 8,
	"IR": 10, "IS": 9, "IT": 7, "JM": 0, "JO": 6, "JP": 4, "KE": 7, "KG": 11,
	"KH": 6, "KP": 6, "KR": 1, "KW": 2, "KZ": 2, "LA": 4, "LB": 2, "LK": 5,
	"LR": 11, "LS": 7, "LT": 6, "LU": 4, "LV": 10, "LY": 9, "MA": 9, "MD": 9,
	"ME": 2, "MG": 8, "MK": 11, "ML": 11, "MM": 6, "MN": 7, "MR": 2, "MW": 11,
	"MX": 3, "MY": 6, "MZ": 7, "NA": 5, "NE": 7, "NG": 5, "NI": 0, "NL": 1,
	"NO": 8, "NP": 6, "NZ": 9, "OM": 0, "PA": 0, "PE": 8, "PG": 2, "PH": 0,
	"PK": 6, "PL": 5, "PT": 1, "PY": 2, "QA": 0, "RO": 11, "RS": 10, "RU": 0,
	"RW": 7, "SA": 10, "SB": 4, "SD": 11, "SE": 6, "SI": 5, "SK": 3, "SL": 3,
	"SN": 3, "SO": 8, "SR": 4, "SS": 5, "SV": 4, "SY": 10, "SZ": 5, "TD": 3,
	"TG": 1, "TH": 3, "TJ": 2, "TL": 6, "TM": 0, "TN": 7, "TR": 2, "TT": 5,
	"TZ": 5, "UA": 1, "UG": 9, "US": 2, "UY": 3, "UZ": 10, "VE": 8, "VN": 7,
	"VU": 7, "YE": 8, "ZA": 6, "ZM": 9, "ZW": 5,
}
static var _font: FontVariation

static func political_color(iso: String, pixels_per_world_unit: float) -> Color:
	var c: Color = PALETTE[COUNTRY_INK.get(iso, 0)]
	# Screen scale, not the UI zoom number: layout changes must not change style.
	c.a = lerpf(0.76,0.10,smoothstep(3.0,22.0,pixels_per_world_unit))
	return c

static func country_font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://assets/fonts/NotoSerif-Variable.ttf")
		_font.variation_opentype = {"wght":600.0,"wdth":90.0}
		_font.spacing_glyph = 1
	return _font

static func label_lines(title: String) -> PackedStringArray:
	var words := title.to_upper().split(" ",false)
	if title.length() < 17 or words.size()<2:
		return PackedStringArray([title.to_upper()])
	var cut := 1
	var balance := 10000
	for i in range(1,words.size()):
		var difference := absi(" ".join(words.slice(0,i)).length()-" ".join(words.slice(i)).length())
		if difference < balance:
			balance = difference
			cut = i
	return PackedStringArray([" ".join(words.slice(0,cut))," ".join(words.slice(cut))])

static func label_size(lines: PackedStringArray, available: Vector2) -> int:
	var font := country_font()
	var longest := 1.0
	for line in lines: longest = maxf(longest,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)
	return floori(minf(clampf(available.x*0.63/longest*24.0,0,28),available.y*0.30/lines.size()))

static func reserve_label(rect: Rect2, occupied: Array, view: Rect2) -> bool:
	if not view.encloses(rect): return false
	for old in occupied:
		if rect.grow(3).intersects(old): return false
	occupied.append(rect)
	return true
