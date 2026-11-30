class_name Hajo
extends Control
## Egy játékos kártyája fent: a kapitány portréja, a játékos neve, a kapitány neve, a kincse (/13) és
## hogy a kapitány képessége elhasználódott-e.

var nev := ""
var kapitany := 0
var pont := 0
var kor_kincs := 0          # a soron lévő játékos még nem biztos kincse
var soron := false
var hasznalt := false
var gep := false
var kiesett := false        # holtversenynél, aki már nincs versenyben
var vezet := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1d13") if not soron else Color("3d2a16")
	sb.border_color = Rajz.ARANY if soron else Rajz.ARANY_SOT
	sb.set_border_width_all(3 if soron else 2)
	sb.set_corner_radius_all(10)
	if soron:
		sb.shadow_color = Color(1, 0.8, 0.3, 0.35)
		sb.shadow_size = 10
	draw_style_box(sb, r)
	var modul := Color(0.4, 0.4, 0.4) if kiesett else Color.WHITE
	var kep_r := Rect2(8, 8, size.x - 16, size.y - 82)
	var t := Rajz.kapitany_kep(kapitany)
	if t:
		Rajz.kep_rajzol(self, t, kep_r, modul)
	else:
		draw_rect(kep_r, Color(0.2, 0.15, 0.1))
		Rajz.szoveg(self, kep_r.position + Vector2(0, kep_r.size.y * 0.65), Nyelv.t("kapnev%d" % kapitany).left(1), 40,
			Rajz.ARANY, kep_r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	draw_rect(kep_r, Rajz.ARANY_SOT, false, 1.5)
	if vezet:
		Rajz.korona(self, Vector2(26, 24), 12)
	# a képesség állapota: arany pont = még megvan, áthúzott = elhasználva
	var p := Vector2(size.x - 22, 22)
	draw_circle(p, 10, Color(0, 0, 0, 0.55))
	if hasznalt:
		draw_arc(p, 7, 0, TAU, 16, Color(0.6, 0.5, 0.4), 2.0, true)
		draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), Color(0.75, 0.4, 0.3), 2.0, true)
	else:
		draw_circle(p, 7, Rajz.ARANY)
	Rajz.betuk()
	var y := size.y - 70
	Rajz.szoveg(self, Vector2(0, y + 16), nev, 17 if nev.length() < 13 else 15, Color("f1e2bd") * modul, size.x,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	Rajz.szoveg(self, Vector2(0, y + 34), Nyelv.t("kapnev%d" % kapitany), 14, Color("cdb88e") * modul, size.x,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.dolt_betu)
	# kincs: érme + szám, alatta sáv 13-ig
	Rajz.erme(self, Vector2(size.x / 2 - 26, y + 50), 9)
	var s := "%d" % pont
	if soron and kor_kincs > 0:
		s += " (+%d)" % kor_kincs
	Rajz.szoveg(self, Vector2(size.x / 2 - 12, y + 57), s, 19, Rajz.ARANY, -1, HORIZONTAL_ALIGNMENT_LEFT, Rajz.cim_betu)
	var sav := Rect2(10, size.y - 9, size.x - 20, 5)
	draw_rect(sav, Color(0, 0, 0, 0.5))
	var ar := clampf(float(pont) / Szabaly.CEL, 0.0, 1.0)
	draw_rect(Rect2(sav.position, Vector2(sav.size.x * ar, sav.size.y)), Color("e8b923"))
	if soron and kor_kincs > 0:
		var ar2 := clampf(float(pont + kor_kincs) / Szabaly.CEL, 0.0, 1.0)
		draw_rect(Rect2(sav.position + Vector2(sav.size.x * ar, 0), Vector2(sav.size.x * (ar2 - ar), sav.size.y)), Color(0.9, 0.75, 0.3, 0.45))
