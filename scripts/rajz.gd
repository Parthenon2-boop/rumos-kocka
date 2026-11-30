class_name Rajz
extends RefCounted
## Képek betöltése (ha még nincs rajz, programból rajzolt helyettesítő) és a közös rajzoló segédek:
## kockák és lapjaik (kincs, hullám, ágyúgolyó), pergamen, szöveg.

const ARANY := Color("e2c06b")
const ARANY_SOT := Color("8a6a2a")
const PERGAMEN := Color("e9dcb8")
const PERGAMEN_SOT := Color("b9a274")
const TINTA := Color("2a1d12")
const VER := Color("c0302a")
const TENGER := Color("2f6f8f")
## a kockák színe: zöld kereskedőhajó, sárga fregatt, piros hadihajó
const KOCKA_SZIN := [Color("3f8a4a"), Color("d9a521"), Color("b0382a")]
const KOCKA_SOT := [Color("24552b"), Color("8a6510"), Color("6e1d16")]

static var _tar := {}
static var cim_betu: Font = null
static var szoveg_betu: Font = null
static var dolt_betu: Font = null


static func betuk() -> void:
	if cim_betu != null:
		return
	cim_betu = load("res://fonts/Cinzel.ttf")
	szoveg_betu = load("res://fonts/EBGaramond.ttf")
	dolt_betu = load("res://fonts/EBGaramond-Italic.ttf")


## art/<ut>.webp vagy .jpg vagy .png; ha nincs, null
static func kep(ut: String) -> Texture2D:
	if _tar.has(ut):
		return _tar[ut]
	var t: Texture2D = null
	for kit in [".webp", ".jpg", ".png"]:
		var p: String = "res://art/" + ut + str(kit)
		if ResourceLoader.exists(p):
			t = load(p)
			break
	_tar[ut] = t
	return t


static func kapitany_kep(k: int) -> Texture2D:
	return kep("kapitany/%d" % k)


# ── Kocka és lapjai ────────────────────────────────────────

## egy kocka: lekerekített négyzet a hajó színében, rajta a lap jele. lap < 0: üres (pohárban, dobás előtt)
static func kocka(c: CanvasItem, kozep: Vector2, meret: float, szin: int, lap: int, forgas := 0.0, modul := Color.WHITE) -> void:
	# élethű kocka (art/kocka/<szín>_<lap>.png), ha megvan
	var t := kep("kocka/%d_%s" % [clampi(szin, 0, 2), str(lap) if lap >= 0 else "ures"])
	if t:
		c.draw_set_transform(kozep, forgas, Vector2.ONE)
		var arnyek := Rect2(-Vector2(meret, meret) / 2.0 + Vector2(meret * 0.05, meret * 0.07), Vector2(meret, meret))
		var sb0 := StyleBoxFlat.new()
		sb0.bg_color = Color(0, 0, 0, 0.4 * modul.a)
		sb0.set_corner_radius_all(int(meret * 0.18))
		c.draw_style_box(sb0, arnyek)
		c.draw_texture_rect(t, Rect2(-Vector2(meret, meret) / 2.0, Vector2(meret, meret)), false, modul)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var sz: Color = KOCKA_SZIN[clampi(szin, 0, 2)] * modul
	var sot: Color = KOCKA_SOT[clampi(szin, 0, 2)] * modul
	c.draw_set_transform(kozep, forgas, Vector2.ONE)
	var r := Rect2(-Vector2(meret, meret) / 2.0, Vector2(meret, meret))
	var sb := StyleBoxFlat.new()
	sb.bg_color = sz
	sb.border_color = sot
	sb.set_border_width_all(maxi(int(meret * 0.05), 2))
	sb.set_corner_radius_all(int(meret * 0.2))
	sb.shadow_color = Color(0, 0, 0, 0.45 * modul.a)
	sb.shadow_size = int(meret * 0.08)
	sb.shadow_offset = Vector2(meret * 0.04, meret * 0.06)
	c.draw_style_box(sb, r)
	# fény a kocka tetején
	c.draw_rect(Rect2(r.position + Vector2(meret * 0.15, meret * 0.08), Vector2(meret * 0.7, meret * 0.1)), Color(1, 1, 1, 0.18 * modul.a))
	if lap >= 0:
		c.draw_circle(Vector2.ZERO, meret * 0.36, Color(PERGAMEN, 0.92 * modul.a))
		lap_jel(c, Vector2.ZERO, meret * 0.3, lap, modul.a)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## a lap jele: 0 kincs (aranyérme), 1 hullám, 2 ágyúgolyó
static func lap_jel(c: CanvasItem, kozep: Vector2, r: float, lap: int, alfa := 1.0) -> void:
	match lap:
		0:
			erme(c, kozep, r, alfa)
		1:
			hullam(c, kozep, r, alfa)
		_:
			agyugolyo(c, kozep, r, alfa)


## élethű ikon (art/ikon/<nev>.png, átlátszó háttérrel) a megadott körbe illesztve; ha nincs, false
static func ikon(c: CanvasItem, nev: String, kozep: Vector2, r: float, alfa := 1.0) -> bool:
	var t := kep("ikon/" + nev)
	if t == null:
		return false
	var ts := t.get_size()
	var ar := (2.0 * r) / maxf(ts.x, ts.y)
	c.draw_texture_rect(t, Rect2(kozep - ts * ar / 2.0, ts * ar), false, Color(1, 1, 1, alfa))
	return true


static func erme(c: CanvasItem, kozep: Vector2, r: float, alfa := 1.0) -> void:
	if ikon(c, "erme", kozep, r * 1.05, alfa):
		return
	c.draw_circle(kozep + Vector2(r * 0.06, r * 0.08), r, Color(0.3, 0.2, 0.0, 0.5 * alfa))
	c.draw_circle(kozep, r, Color(Color("e8b923"), alfa))
	c.draw_circle(kozep, r * 0.78, Color(Color("f6d55c"), alfa))
	c.draw_arc(kozep, r * 0.78, 0, TAU, 28, Color(Color("b8860b"), alfa), maxf(r * 0.08, 1.0), true)
	# koponya helyett egy egyszerű korona-jel az érmén
	var k := r * 0.42
	var pts := PackedVector2Array([kozep + Vector2(-k, k * 0.5), kozep + Vector2(-k, -k * 0.35), kozep + Vector2(-k * 0.5, k * 0.05),
		kozep + Vector2(0, -k * 0.7), kozep + Vector2(k * 0.5, k * 0.05), kozep + Vector2(k, -k * 0.35), kozep + Vector2(k, k * 0.5)])
	c.draw_colored_polygon(pts, Color(Color("b8860b"), alfa))


static func agyugolyo(c: CanvasItem, kozep: Vector2, r: float, alfa := 1.0) -> void:
	if ikon(c, "agyugolyo", kozep, r * 1.15, alfa):
		return
	c.draw_circle(kozep, r * 0.95, Color(0.08, 0.08, 0.1, alfa))
	c.draw_circle(kozep + Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.3 * alfa))
	# kanóc és szikra
	var k := kozep + Vector2(r * 0.55, -r * 0.65)
	c.draw_line(k, k + Vector2(r * 0.3, -r * 0.3), Color(Color("8a6a2a"), alfa), maxf(r * 0.12, 1.5), true)
	var s := k + Vector2(r * 0.35, -r * 0.38)
	for i in 6:
		var sz := TAU * i / 6.0
		c.draw_line(s, s + Vector2(cos(sz), sin(sz)) * r * 0.25, Color(Color("ffb02e"), alfa), maxf(r * 0.08, 1.0), true)
	c.draw_circle(s, r * 0.1, Color(Color("fff3b0"), alfa))


static func hullam(c: CanvasItem, kozep: Vector2, r: float, alfa := 1.0) -> void:
	if ikon(c, "hullam", kozep, r * 1.1, alfa):
		return
	for sor in 3:
		var pts := PackedVector2Array()
		var y := kozep.y + (sor - 1) * r * 0.55
		for i in 13:
			var x := kozep.x - r + 2.0 * r * i / 12.0
			pts.append(Vector2(x, y + sin(i * 0.9 + sor) * r * 0.16))
		c.draw_polyline(pts, Color(Color("2f7fb0") if sor != 1 else Color("5fb3d9"), alfa), maxf(r * 0.16, 1.6), true)


## a pohár (bőrkupa), benne a még meglévő kockák száma színenként
static func pohar(c: CanvasItem, kozep: Vector2, r: float) -> void:
	if ikon(c, "pohar", kozep, r * 1.25):
		return
	var pts := PackedVector2Array([kozep + Vector2(-r * 0.8, -r), kozep + Vector2(r * 0.8, -r),
		kozep + Vector2(r * 0.62, r), kozep + Vector2(-r * 0.62, r)])
	c.draw_colored_polygon(pts, Color("5a3a22"))
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("2e1c10"), 3.0, true)
	for i in 3:
		var y := kozep.y - r * 0.55 + i * r * 0.6
		c.draw_line(Vector2(kozep.x - r * 0.72 + i * r * 0.05, y), Vector2(kozep.x + r * 0.72 - i * r * 0.05, y), Color("7a5232"), 2.0, true)
	c.draw_line(kozep + Vector2(-r * 0.85, -r), kozep + Vector2(r * 0.85, -r), Color("c9a25a"), 5.0, true)


static func korona(c: CanvasItem, kozep: Vector2, r: float) -> void:
	var pts := PackedVector2Array([kozep + Vector2(-r, r * 0.6), kozep + Vector2(-r, -r * 0.2), kozep + Vector2(-r * 0.5, r * 0.15),
		kozep + Vector2(0, -r * 0.7), kozep + Vector2(r * 0.5, r * 0.15), kozep + Vector2(r, -r * 0.2), kozep + Vector2(r, r * 0.6)])
	c.draw_colored_polygon(pts, ARANY)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), ARANY_SOT, 1.5, true)


## pergamen lap kerettel
static func pergamen(c: CanvasItem, r: Rect2, sotet := false) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2a1c") if sotet else PERGAMEN
	sb.border_color = ARANY_SOT if not sotet else ARANY
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(2, 3)
	c.draw_style_box(sb, r)
	var bel := r.grow(-6)
	c.draw_rect(bel, Color(ARANY_SOT, 0.6) if not sotet else Color(ARANY, 0.35), false, 1.0)


static func szoveg(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_CENTER, betu: Font = null) -> void:
	betuk()
	var f: Font = betu if betu != null else szoveg_betu
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


static func kep_rajzol(c: CanvasItem, t: Texture2D, r: Rect2, modul := Color.WHITE, fuggoleges := 0.12) -> void:
	# kitölti a téglalapot az arány megtartásával (a túllógó részt levágja). Függőlegesen nem középről
	# vágunk, hanem a kép teteje felé igazítva (0 = a teteje marad meg), hogy a fejek ne lógjanak le.
	var ts := t.get_size()
	var ar := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var meret := r.size / ar
	var forras := Rect2(Vector2((ts.x - meret.x) / 2.0, (ts.y - meret.y) * fuggoleges), meret)
	c.draw_texture_rect_region(t, r, forras, modul)
