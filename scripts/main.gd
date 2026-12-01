extends Control
## RUMOS KOCKA – menük, asztal, körök, animációk, online szoba.

const VERZIO := "1.1.7"
const GEP_NEVEK := ["Sós Samu", "Kampós Kata", "Vén Vendel", "Tengeri Teri", "Csontos Csaba", "Hordó Hugó"]
## a gépi kalózok neve a kapitányuk neméhez igazodik (a játék indításakor)
const GEP_NOI := ["Kampós Kata", "Tengeri Teri", "Sós Sári", "Viharos Vilma"]
const GEP_FERFI := ["Sós Samu", "Vén Vendel", "Csontos Csaba", "Hordó Hugó", "Rozsdás Rudi", "Bátor Barnabás"]
const CSET_DB := 6

var mod := ""                 # "helyi", "gazda", "vendeg"
var a: Dictionary = {}
var helyek: Array = []        # {tipus: ember/gep/tavoli/kiesett, nev, azon, kulcs}
var en := -1                  # online: az én helyem
var jatek_fut := false

var _kepernyo: Control
var _anim := false
var _latott := 0
var _gep_ido := 0.0
var _vege_mutatva := false
var _fedo: Control = null
var _gazda_csend := 0.0
var _latott_gazda := {}
var _el_t := 0.0
var _kuldott_lepes := -1
var _auto := false             # próbafuttatás: a saját lépéseimet is a gép teszi meg
var _oktato: Node = null       # oktatóvideó-mód (scripts/oktato.gd)
var _ujra_frissit := false
var _v_soron := 0              # akinek a körét éppen mutatjuk (animáció közben eltérhet az állapottól)
var _hazavitt := false         # a mutatott kör kincse már a kártyán van (nem kell „(+N)”)
var _pont_kep := {}            # animáció közben: játékos → a kártyáján mutatott pont

# asztal elemei
var _hajok: Array = []
var _tal: Tal
var _naplo: RichTextLabel
var _kap_kep: TextureRect
var _kap_nev: Label
var _kap_szoveg: RichTextLabel
var _akcio: VBoxContainer
var _ido: Label
var _kor_l: Label
var _cset_kinek: OptionButton


func _ready() -> void:
	Rajz.betuk()
	theme = _tema()
	Halo.uzenet.connect(_halo_uzenet)
	Halo.allapot_valtozott.connect(_halo_allapot)
	get_tree().auto_accept_quit = true
	if bool(Adat.beall["teljes"]) and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var args := OS.get_cmdline_user_args()
	for p in args:
		if p.begins_with("--kep="):
			_kepernyokep(p.trim_prefix("--kep="), args)
			return
		if p.begins_with("--oktato="):
			_oktato_mod(p.trim_prefix("--oktato="))
			return
		if p.begins_with("--proba-gazda="):
			_halo_proba(p.trim_prefix("--proba-gazda="), true)
			return
		if p.begins_with("--proba-vendeg="):
			_halo_proba(p.trim_prefix("--proba-vendeg="), false)
			return
	_fomenu()


# ── Kinézet ────────────────────────────────────────────────

func _stilus(szin: Color, keret: Color, sarok := 8, vastag := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = szin
	s.border_color = keret
	s.set_border_width_all(vastag)
	s.set_corner_radius_all(sarok)
	s.set_content_margin_all(8)
	return s


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = Rajz.szoveg_betu
	t.default_font_size = 20
	for o in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", o, _stilus(Color("2b1e14"), Color("8a6a2a")))
		t.set_stylebox("hover", o, _stilus(Color("45301c"), Color("e2c06b")))
		t.set_stylebox("pressed", o, _stilus(Color("1a110a"), Color("e2c06b")))
		t.set_stylebox("disabled", o, _stilus(Color(0.13, 0.1, 0.08, 0.8), Color("4a3d2c")))
		t.set_stylebox("focus", o, StyleBoxEmpty.new())
		t.set_color("font_color", o, Color("f1e2bd"))
		t.set_color("font_hover_color", o, Color("fff3d0"))
		t.set_color("font_disabled_color", o, Color("7d705c"))
		t.set_font("font", o, Rajz.cim_betu)
		t.set_font_size("font_size", o, 18)
	t.set_stylebox("panel", "PanelContainer", _stilus(Color(0.08, 0.055, 0.04, 0.9), Color("8a6a2a"), 12))
	t.set_stylebox("normal", "LineEdit", _stilus(Color("1a120c"), Color("6b5330")))
	t.set_stylebox("focus", "LineEdit", _stilus(Color("1a120c"), Color("e2c06b")))
	t.set_color("font_color", "LineEdit", Color("f1e2bd"))
	t.set_color("font_color", "Label", Color("f1e2bd"))
	t.set_color("default_color", "RichTextLabel", Color("eadbb8"))
	t.set_font("normal_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("italics_font", "RichTextLabel", Rajz.dolt_betu)
	t.set_font("bold_font", "RichTextLabel", Rajz.cim_betu)
	t.set_font_size("normal_font_size", "RichTextLabel", 17)
	t.set_font_size("bold_font_size", "RichTextLabel", 16)
	t.set_font_size("italics_font_size", "RichTextLabel", 17)
	t.set_stylebox("panel", "PopupMenu", _stilus(Color("1f160e"), Color("8a6a2a")))
	return t


func _uj_kepernyo(hatter := true) -> Control:
	if _kepernyo:
		_kepernyo.queue_free()
	_fedo = null
	_tal = null
	_kepernyo = Control.new()
	_kepernyo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_kepernyo)
	if hatter:
		var h := TextureRect.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.texture = Rajz.kep("hatter")
		h.modulate = Color(0.75, 0.7, 0.65)
		_kepernyo.add_child(h)
		if h.texture == null:
			var cr := ColorRect.new()
			cr.set_anchors_preset(Control.PRESET_FULL_RECT)
			cr.color = Color("14202a")
			_kepernyo.add_child(cr)
	return _kepernyo


func _panel(szulo: Control, szel := 480.0) -> VBoxContainer:
	var kozep := CenterContainer.new()
	kozep.set_anchors_preset(Control.PRESET_FULL_RECT)
	szulo.add_child(kozep)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = szel
	kozep.add_child(p)
	var m := MarginContainer.new()
	for o in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + o, 18)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


func _cimke(szulo: Node, s: String, meret := 20, kozepre := true, cim := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", meret)
	if cim:
		l.add_theme_font_override("font", Rajz.cim_betu)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	if kozepre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	szulo.add_child(l)
	return l


func _gomb(szulo: Node, s: String, mit: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.pressed.connect(func():
		Hang.szol("kattint")
		mit.call())
	szulo.add_child(b)
	return b


func _sor(szulo: Node, felirat: String, elem: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	szulo.add_child(h)
	var l := _cimke(h, felirat, 19, false)
	l.custom_minimum_size.x = 170
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	elem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(elem)


func _valaszto(elemek: Array, kiv: int) -> OptionButton:
	var o := OptionButton.new()
	for e in elemek:
		o.add_item(str(e))
	o.select(kiv)
	return o


func _csuszka(ertek: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = ertek
	s.custom_minimum_size.x = 200
	return s


static func _ido_szoveg(mp: float) -> String:
	var m := int(mp) / 60
	return "%d:%02d" % [m, int(mp) % 60]


# ── Menük ──────────────────────────────────────────────────

func _fomenu(hiba := "") -> void:
	Halo.bezar()
	jatek_fut = false
	mod = ""
	var k := _uj_kepernyo()
	var v := _panel(k, 440)
	var cim := _cimke(v, Nyelv.t("cim"), 54, true, true)
	cim.add_theme_constant_override("outline_size", 8)
	cim.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_cimke(v, Nyelv.t("alcim"), 18).add_theme_font_override("font", Rajz.dolt_betu)
	if hiba != "":
		_cimke(v, hiba, 18).add_theme_color_override("font_color", Color("ff8a6a"))
	var sz := _gomb(v, Nyelv.t("szabaly"), _szabaly_menu)
	sz.add_theme_stylebox_override("normal", _stilus(Color("4a3416"), Color("e2c06b")))
	if not Adat.mentett_jatek().is_empty():
		_gomb(v, Nyelv.t("folytat"), _folytat)
	_gomb(v, Nyelv.t("uj_jatek"), _uj_jatek_menu)
	_gomb(v, Nyelv.t("online"), _online_menu)
	_gomb(v, Nyelv.t("flottam") + "  (%d / %d)" % [_flotta_db(), Szabaly.KAPITANY_DB], _flotta_menu)
	_gomb(v, Nyelv.t("stat"), _stat_menu)
	_gomb(v, Nyelv.t("beall"), _beall_menu)
	if not OS.has_feature("web"):
		_gomb(v, Nyelv.t("kilep"), func(): get_tree().quit())
	_cimke(v, "v" + VERZIO, 13).modulate = Color(1, 1, 1, 0.5)


func _szabaly_szoveg_panel(v: VBoxContainer, magas := 470.0) -> void:
	var g := ScrollContainer.new()
	g.custom_minimum_size = Vector2(860, magas)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(g)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 840
	var s: String = Nyelv.t("szabaly_szoveg")
	for k in Szabaly.KAPITANY_DB:
		s += "\n• [b]%s[/b] – %s" % [Nyelv.t("kapnev%d" % k), Nyelv.t("kap%d" % k)]
	r.text = s + "\n\n" + Nyelv.t("zsakmany_szabaly") + "\n\n" + Nyelv.t("szabaly_tipp")
	g.add_child(r)


func _szabaly_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 900)
	_cimke(v, Nyelv.t("szabaly"), 32, true, true)
	_szabaly_szoveg_panel(v)
	# az oktatóvideó a honlapon van (a lap nyelvén mutatja a feliratot)
	_gomb(v, Nyelv.t("oktato_video"), func():
		OS.shell_open("https://parthenon2-boop.github.io/birodalom/rumos-kocka.html?lang=%s#oktato-video" % Nyelv.aktualis))
	_gomb(v, Nyelv.t("vissza"), vissza if vissza.is_valid() else _fomenu)


func _uj_jatek_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 760)
	_cimke(v, Nyelv.t("uj_jatek"), 32, true, true)
	_cimke(v, Nyelv.t("uj_magyaraz"), 16)
	var sorok: Array = []
	for i in Szabaly.MAX_JATEKOS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		_cimke(h, "%d." % (i + 1), 19, false).custom_minimum_size.x = 30
		var tip := _valaszto([Nyelv.t("ember"), Nyelv.t("gep"), Nyelv.t("ures")], 0 if i == 0 else (1 if i < 3 else 2))
		tip.custom_minimum_size.x = 170
		h.add_child(tip)
		var n := LineEdit.new()
		n.max_length = 16
		n.text = Adat.nev() if i == 0 else GEP_NEVEK[i]
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		# kapitány: embernél választható (hogy a portré illjen hozzá), a gép sorsol
		var kap := _valaszto([Nyelv.t("kap_veletlen")] + range(Szabaly.KAPITANY_DB).map(func(k): return Nyelv.t("kapnev%d" % k)), 0)
		kap.custom_minimum_size.x = 190
		kap.visible = tip.selected == 0
		h.add_child(kap)
		tip.item_selected.connect(func(x): kap.visible = x == 0)
		sorok.append([tip, n, kap])
	var info := _cimke(v, "", 16)
	var indit := Button.new()
	var ellenoriz := func():
		var db := 0
		var ember := 0
		for s in sorok:
			if s[0].selected != 2:
				db += 1
			if s[0].selected == 0:
				ember += 1
		indit.disabled = db < Szabaly.MIN_JATEKOS or ember == 0
		info.text = Nyelv.t("letszam") % db if not indit.disabled else Nyelv.t("keves")
	for s in sorok:
		s[0].item_selected.connect(func(_x): ellenoriz.call())
	ellenoriz.call()
	indit.text = Nyelv.t("indit")
	indit.pressed.connect(func():
		helyek = []
		for s in sorok:
			if s[0].selected == 2:
				continue
			var nev: String = s[1].text.strip_edges()
			if nev == "":
				nev = GEP_NEVEK[helyek.size()]
			helyek.append({"tipus": "ember" if s[0].selected == 0 else "gep", "nev": nev.left(16), "azon": "",
				"kapitany": s[2].selected - 1 if s[0].selected == 0 else -1})
		if helyek[0]["tipus"] == "ember" and str(helyek[0]["nev"]) != Adat.nev():
			Adat.beall["nev"] = helyek[0]["nev"]
			Adat.ment_beall()
		mod = "helyi"
		_indit_uj())
	v.add_child(indit)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _beall_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 560)
	_cimke(v, Nyelv.t("beall"), 32, true, true)
	var nev := LineEdit.new()
	nev.max_length = 16
	nev.text = Adat.nev() if str(Adat.beall["nev"]).strip_edges() != "" or Fiok.nev != "" else ""   # alapból a fiók neve
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ny := _valaszto(Nyelv.NYELVEK.map(func(x): return Nyelv.NEVEK[x]), Nyelv.NYELVEK.find(Adat.beall["nyelv"]))
	_sor(v, Nyelv.t("nyelv"), ny)
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero())
	var h := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), h)
	h.value_changed.connect(func(x): Adat.beall["hang"] = x; Hang.szol("erme"))
	var tempok := [0.7, 1.0, 1.5]
	var te := _valaszto([Nyelv.t("lassu"), Nyelv.t("normal"), Nyelv.t("gyors")], maxi(tempok.find(float(Adat.beall["tempo"])), 1))
	_sor(v, Nyelv.t("tempo"), te)
	var tk := CheckBox.new()
	tk.button_pressed = bool(Adat.beall["teljes"])
	tk.text = Nyelv.t("teljes")
	if not OS.has_feature("web"):
		v.add_child(tk)
	_gomb(v, Nyelv.t("ment"), func():
		Adat.beall["nev"] = nev.text.strip_edges().left(16)
		Adat.beall["nyelv"] = Nyelv.NYELVEK[ny.selected]
		Nyelv.aktualis = Adat.beall["nyelv"]
		Adat.beall["tempo"] = tempok[te.selected]
		if not OS.has_feature("web") and tk.button_pressed != bool(Adat.beall["teljes"]):
			Adat.beall["teljes"] = tk.button_pressed
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tk.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED)
		Adat.ment_beall()
		if vissza.is_valid():
			vissza.call()
		else:
			_fomenu())


func _flotta_db() -> int:
	var n := 0
	for k in Szabaly.KAPITANY_DB:
		n += 1 if Adat.hajo_db(k) > 0 else 0
	return n


## a meccseken elnyert hajók gyűjteménye
func _flotta_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 900)
	_cimke(v, Nyelv.t("flottam"), 32, true, true)
	var n := _flotta_db()
	_cimke(v, Nyelv.t("admiralis") if n == Szabaly.KAPITANY_DB else Nyelv.t("flotta_magyaraz") % [n, Szabaly.KAPITANY_DB], 17)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	for kap in Szabaly.KAPITANY_DB:
		var db := Adat.hajo_db(kap)
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(270, 0)
		g.add_child(p)
		var pv := VBoxContainer.new()
		p.add_child(pv)
		var kp := TextureRect.new()
		kp.texture = Rajz.kep("hajo/%d" % kap)
		kp.custom_minimum_size = Vector2(250, 150)
		kp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		kp.modulate = Color.WHITE if db > 0 else Color(0.12, 0.1, 0.09)
		pv.add_child(kp)
		_cimke(pv, Nyelv.t("hajonev%d" % kap) if db > 0 else "?", 18, true, true)
		var al := _cimke(pv, Nyelv.t("kapnev%d" % kap) + ("  ·  ×%d" % db if db > 0 else "  ·  " + Nyelv.t("meg_nincs")), 14)
		al.add_theme_font_override("font", Rajz.dolt_betu)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _stat_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 520)
	_cimke(v, Nyelv.t("stat"), 32, true, true)
	var s := Adat.stat
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	var sorok := [["s_jatszott", int(s["jatszott"])],
		["s_nyert", "%d (%d%%)" % [int(s["nyert"]), int(100.0 * s["nyert"] / maxf(s["jatszott"], 1))]],
		["s_kincs", int(s["kincs"])],
		["s_legjobb", int(s["legjobb"])],
		["s_sullyed", int(s["sullyed"])],
		["s_kepesseg", int(s["kepesseg"])],
		["s_ido", _ido_szoveg(float(s["ido"]))]]
	for sor in sorok:
		_cimke(g, Nyelv.t(sor[0]), 19, false)
		var l := _cimke(g, str(sor[1]), 19, false)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	var torol: Button
	torol = _gomb(v, Nyelv.t("stat_torol"), func():
		if torol.text != Nyelv.t("biztos"):
			torol.text = Nyelv.t("biztos")
		else:
			Adat.stat_torol()
			_stat_menu())
	_gomb(v, Nyelv.t("vissza"), _fomenu)


# ── Online szoba ───────────────────────────────────────────

func _online_menu() -> void:
	var v := _panel(_uj_kepernyo(), 500)
	_cimke(v, Nyelv.t("online"), 32, true, true)
	Fiok.beolvas()
	if not Fiok.belepve():
		_cimke(v, Nyelv.t("belepes_kell_web" if OS.has_feature("web") else "belepes_kell"), 17).custom_minimum_size.x = 460
		if OS.has_feature("web"):
			_gomb(v, Nyelv.t("belepes"), func(): JavaScriptBridge.eval("window.open('../../fiok.html', '_blank')", true))
		else:
			var fn := LineEdit.new()
			fn.placeholder_text = Nyelv.t("fioknev_email")
			v.add_child(fn)
			var jsz := LineEdit.new()
			jsz.placeholder_text = Nyelv.t("jelszo")
			jsz.secret = true
			v.add_child(jsz)
			var uz := _cimke(v, "", 15)
			var bg: Button
			bg = _gomb(v, Nyelv.t("belep_itt"), func():
				if fn.text.strip_edges() == "" or jsz.text == "":
					return
				bg.disabled = true
				uz.text = "…"
				Fiok.belep(fn.text.strip_edges(), jsz.text, func(hiba: String):
					if hiba == "":
						_online_menu()
					else:
						bg.disabled = false
						uz.text = Nyelv.t("belep_rossz" if hiba == "rossz" else "h_szerver")))
		_gomb(v, Nyelv.t("ujra_nez"), _online_menu)
		_gomb(v, Nyelv.t("vissza"), _fomenu)
		return
	if str(Adat.beall["nev"]).strip_edges() == "" and Fiok.nev != "":
		Adat.beall["nev"] = Fiok.nev.left(16)
		Adat.ment_beall()
	var nev := LineEdit.new()
	nev.max_length = 16
	nev.text = str(Adat.beall["nev"])
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ment := func():
		Adat.beall["nev"] = nev.text.strip_edges()
		Adat.ment_beall()
	_gomb(v, Nyelv.t("szoba_uj"), func():
		ment.call()
		_szoba_nyit(Halo.uj_kod()))
	var kod := LineEdit.new()
	kod.max_length = 7
	kod.placeholder_text = "ABC234"
	_sor(v, Nyelv.t("kod"), kod)
	_gomb(v, Nyelv.t("szoba_be"), func():
		ment.call()
		if kod.text.strip_edges().replace("-", "").length() >= 6:
			_csatlakozas(kod.text))
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _szoba_nyit(kod: String) -> void:
	mod = "gazda"
	en = 0
	jatek_fut = false
	helyek = [{"tipus": "ember", "nev": Adat.nev(), "azon": Adat.beall["azon"], "kulcs": true}]
	_latott_gazda = {}
	_varakozo()
	await get_tree().process_frame
	Halo.gazda_kulcs()
	Halo.csatlakozik(kod)


func _csatlakozas(kod: String) -> void:
	mod = "vendeg"
	helyek = []
	a = {}
	en = -1
	jatek_fut = false
	_gazda_csend = 0.0
	Halo.csatlakozik(kod)
	_varakozo()


func _varakozo() -> void:
	var v := _panel(_uj_kepernyo(), 420)
	_cimke(v, Nyelv.t("kapcsol"), 24)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _lobbi() -> void:
	var v := _panel(_uj_kepernyo(), 700)
	_cimke(v, Nyelv.t("kod_kuld" if mod == "gazda" else "varunk"), 18)
	var kl := _cimke(v, Halo.kod.substr(0, 3) + "-" + Halo.kod.substr(3), 46, true, true)
	kl.add_theme_color_override("font_color", Color("ffcf5a"))
	if mod == "gazda":
		_gomb(v, Nyelv.t("masol"), func(): DisplayServer.clipboard_set(Halo.kod))
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 40)
	v.add_child(racs)
	for i in Szabaly.MAX_JATEKOS:
		var s: String = Nyelv.t("ures")
		if i < helyek.size():
			s = str(helyek[i]["nev"])
			if helyek[i]["tipus"] == "gep":
				s += "  (%s)" % Nyelv.t("gep")
			elif not bool(helyek[i].get("kulcs", true)):
				s += "  …"
		_cimke(racs, "%d.  %s" % [i + 1, s], 19, false)
	if mod == "gazda":
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		_gomb(h, Nyelv.t("gep_be"), func():
			if helyek.size() < Szabaly.MAX_JATEKOS:
				helyek.append({"tipus": "gep", "nev": GEP_NEVEK[helyek.size()], "azon": "", "kulcs": true})
				_lobbi_kuld()
				_lobbi())
		_gomb(h, Nyelv.t("gep_ki"), func():
			for i in range(helyek.size() - 1, 0, -1):
				if helyek[i]["tipus"] == "gep":
					helyek.remove_at(i)
					break
			_lobbi_kuld()
			_lobbi())
		var kesz := true
		for x in helyek:
			if not bool(x.get("kulcs", true)):
				kesz = false
		var indit := _gomb(v, Nyelv.t("indit"), func():
			_indit_uj())
		indit.disabled = helyek.size() < Szabaly.MIN_JATEKOS or not kesz
		if helyek.size() < Szabaly.MIN_JATEKOS:
			_cimke(v, Nyelv.t("keves"), 15)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _helyek_lista() -> Array:
	return helyek.map(func(h): return {"nev": h["nev"], "tipus": h["tipus"], "azon": h["azon"], "kulcs": bool(h.get("kulcs", true))})


func _lobbi_kuld() -> void:
	Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})


func _halo_allapot(s: String) -> void:
	if s == "kesz":
		if mod == "gazda":
			if jatek_fut:
				_allapot_kuld()
			else:
				_lobbi_kuld()
				_lobbi()
		elif mod == "vendeg":
			Halo.kuld({"t": "be", "azon": Adat.beall["azon"], "nev": Adat.nev(), "v": Halo.PROTOKOLL})
	else:
		_fomenu(Nyelv.t("h_bontva" if s == "bontva" else "h_szerver"))


func _hely_azon(azon: String) -> int:
	for i in helyek.size():
		if azon != "" and str(helyek[i]["azon"]) == azon:
			return i
	return -1


func _halo_uzenet(m: Dictionary) -> void:
	var t := str(m.get("t", ""))
	var azon := str(m.get("azon", ""))
	if t == "cset":
		if jatek_fut:
			_cset_mutat(int(m.get("i", -1)), int(m.get("k", 0)))
		return
	if mod == "gazda":
		var i := _hely_azon(azon)
		if i >= 0:
			_latott_gazda[azon] = 0.0
			if helyek[i]["tipus"] == "kiesett":
				helyek[i]["tipus"] = "tavoli"
				_naplo_ir(Nyelv.t("n_visszajott") % helyek[i]["nev"], Color("9fd27a"))
		match t:
			"be":
				if int(m.get("v", 0)) != Halo.PROTOKOLL:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_verzio"})
				elif i >= 0:
					if jatek_fut:
						Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})
						_allapot_kuld()
					else:
						_lobbi_kuld()
				elif not jatek_fut and helyek.size() < Szabaly.MAX_JATEKOS and azon != "":
					var n := str(m.get("nev", "")).strip_edges().left(16)
					helyek.append({"tipus": "tavoli", "nev": n if n != "" else Nyelv.t("jatekos"), "azon": azon, "kulcs": false})
					_latott_gazda[azon] = 0.0
					Hang.szol("csengo")
					_lobbi_kuld()
					_lobbi()
				else:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_tele"})
			"kulcs":
				if i >= 0 and Halo.vendeg_kulcs_fogad(azon, str(m.get("k", ""))):
					helyek[i]["kulcs"] = true
					if jatek_fut:
						_allapot_kuld()
					else:
						_lobbi_kuld()
						_lobbi()
			"lep":
				if jatek_fut and i >= 0 and Halo.vendeg_aes.has(azon):
					var lm := Halo.nyit(Halo.vendeg_aes[azon], str(m.get("z", "")))
					if not lm.is_empty():
						_lep(i, lm)
	elif mod == "vendeg":
		if t in ["lobbi", "all", "el"]:
			_gazda_csend = 0.0
		match t:
			"nem":
				if azon == Adat.beall["azon"]:
					_fomenu(Nyelv.t(str(m.get("ok", "h_tele"))))
			"lobbi":
				var pem := str(m.get("pem", ""))
				helyek = m.get("helyek", [])
				en = _hely_azon(Adat.beall["azon"])
				if en >= 0 and pem != "":
					var sajat: Dictionary = helyek[en]
					if not bool(sajat.get("kulcs", false)) or Halo.sajat_aes.is_empty():
						Halo.kuld({"t": "kulcs", "azon": Adat.beall["azon"], "k": Halo.vendeg_kulcs(pem)})
				if not jatek_fut and en >= 0:
					_lobbi()
			"all":
				helyek = m.get("helyek", [])
				var i := _hely_azon(Adat.beall["azon"])
				if i < 0 or not m.get("a") is Dictionary:
					return
				en = i
				var uj: Dictionary = Szabaly.normalizal(m["a"])
				var uj_jatek := not jatek_fut or int(uj.get("lepes", 0)) < int(a.get("lepes", 0))
				a = uj
				if uj_jatek:
					_latott = maxi(a["naplo"].size() - 1, 0)
					_asztal()
				_ujra_frissit = true


## a gazda mindenkinek elküldi az állapotot (a kockajátékban nincs titok; csak a véletlen magját rejtjük el)
func _allapot_kuld() -> void:
	var nyilt: Dictionary = a.duplicate(true)
	nyilt["rng"] = 0
	Halo.kuld({"t": "all", "a": nyilt, "helyek": _helyek_lista()})


func _kuld_lepes(lm: Dictionary) -> void:
	Halo.kuld({"t": "lep", "azon": Adat.beall["azon"], "z": Halo.zar(Halo.sajat_aes, lm)})


# ── Játék indítása ─────────────────────────────────────────

func _indit_uj() -> void:
	var jk: Array = []
	for h in helyek:
		jk.append({"nev": h["nev"], "gep": h["tipus"] == "gep", "kapitany": int(h.get("kapitany", -1))})
	a = Szabaly.uj(jk, randi())
	_gep_nevek()
	_vege_mutatva = false
	if mod == "gazda":
		en = 0
		_allapot_kuld()
	_latott = a["naplo"].size()
	_asztal()
	_mentes()
	Hang.szol("harang")


## a gépi kalózok a kapitányuk neméhez illő nevet kapnak (női kapitányhoz női név, férfihez férfi)
func _gep_nevek() -> void:
	var foglalt := {}
	for j in a["jatekosok"]:
		if not j["gep"]:
			foglalt[str(j["nev"])] = true
	for i in a["jatekosok"].size():
		var j: Dictionary = a["jatekosok"][i]
		if not j["gep"]:
			continue
		var lista: Array = GEP_NOI if Szabaly.KAPITANY_NO[int(j["kapitany"])] else GEP_FERFI
		for n in lista:
			if not foglalt.has(n):
				j["nev"] = n
				foglalt[n] = true
				break
		if i < helyek.size():
			helyek[i]["nev"] = j["nev"]


func _folytat() -> void:
	var m := Adat.mentett_jatek()
	if m.is_empty():
		_fomenu()
		return
	a = Szabaly.normalizal(m["a"])
	helyek = m["helyek"]
	mod = "helyi"
	_vege_mutatva = false
	_latott = a["naplo"].size()
	_asztal()


func _mentes() -> void:
	if mod == "helyi" and jatek_fut and int(a["nyertes"]) < 0:
		Adat.ment_jatek({"a": a, "helyek": helyek})


func _emberek() -> Array:
	var r: Array = []
	for i in helyek.size():
		if helyek[i]["tipus"] == "ember":
			r.append(i)
	return r


func _helyi_ember(i: int) -> bool:
	if i < 0 or i >= helyek.size():
		return false
	if mod == "helyi":
		return helyek[i]["tipus"] == "ember"
	return i == en


## kinek a nevében lép a gép: gépi játékos, vagy kiesett online játékos (a gazdánál)
func _gepi(i: int) -> bool:
	var t: String = helyek[i]["tipus"]
	return t == "gep" or (mod == "gazda" and t == "kiesett") or (_auto and _helyi_ember(i))


func _jnev(i: int) -> String:
	if i < 0 or i >= a.get("jatekosok", []).size():
		return "?"
	return str(a["jatekosok"][i]["nev"])


# ── Az asztal ──────────────────────────────────────────────

func _asztal() -> void:
	jatek_fut = true
	_anim = false
	var k := _uj_kepernyo()
	(k.get_child(0) as CanvasItem).modulate = Color(0.55, 0.5, 0.48)
	# menü (rajzolt ikon: a „≡” jel nincs meg minden betűben)
	var szunet := Button.new()
	szunet.position = Vector2(12, 10)
	szunet.custom_minimum_size = Vector2(52, 44)
	szunet.tooltip_text = Nyelv.t("szunet")
	var ikon := Control.new()
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.set_anchors_preset(Control.PRESET_FULL_RECT)
	ikon.draw.connect(func():
		for i in 3:
			ikon.draw_line(Vector2(15, 14 + i * 8), Vector2(37, 14 + i * 8), Rajz.ARANY, 3.0, true))
	szunet.add_child(ikon)
	szunet.pressed.connect(_szunet_menu)
	k.add_child(szunet)
	_ido = _cimke(k, "", 15, false)
	_ido.position = Vector2(14, 62)
	_kor_l = _cimke(k, "", 15, false)
	_kor_l.position = Vector2(14, 84)
	# játékosok
	_hajok = []
	var n: int = a["jatekosok"].size()
	var w := minf(190.0, (1180.0 - (n - 1) * 12.0) / n)
	var x0 := 76.0 + (1188.0 - (n * w + (n - 1) * 12.0)) / 2.0
	for i in n:
		var h := Hajo.new()
		h.position = Vector2(x0 + i * (w + 12.0), 8)
		h.size = Vector2(w, 170)
		var j: Dictionary = a["jatekosok"][i]
		h.tooltip_text = "%s\n%s" % [Nyelv.t("kapnev%d" % int(j["kapitany"])), Nyelv.t("kap%d" % int(j["kapitany"]))]
		k.add_child(h)
		_hajok.append(h)
	# középen az asztal
	_tal = Tal.new()
	_tal.position = Vector2(16, 188)
	_tal.size = Vector2(948, 334)
	k.add_child(_tal)
	# jobbra a napló és a gyors mondatok
	var np := PanelContainer.new()
	np.position = Vector2(978, 188)
	np.size = Vector2(286, 334)
	k.add_child(np)
	var nv := VBoxContainer.new()
	np.add_child(nv)
	_naplo = RichTextLabel.new()
	_naplo.bbcode_enabled = true
	_naplo.scroll_following = true
	_naplo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_naplo.add_theme_font_size_override("normal_font_size", 15)
	_naplo.add_theme_font_size_override("bold_font_size", 14)
	nv.add_child(_naplo)
	var cs := HBoxContainer.new()
	nv.add_child(cs)
	_cset_kinek = OptionButton.new()
	_cset_kinek.visible = false
	var cm := MenuButton.new()
	cm.text = Nyelv.t("mondd")
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm.flat = false
	for c in CSET_DB:
		cm.get_popup().add_item(Nyelv.t("cs%d" % c), c)
	cm.get_popup().id_pressed.connect(_cset_kuld)
	cs.add_child(cm)
	# lent balra: a soron lévő kapitány
	var kp := PanelContainer.new()
	kp.position = Vector2(16, 534)
	kp.size = Vector2(500, 176)
	k.add_child(kp)
	var kh := HBoxContainer.new()
	kh.add_theme_constant_override("separation", 12)
	kp.add_child(kh)
	_kap_kep = TextureRect.new()
	_kap_kep.custom_minimum_size = Vector2(120, 156)
	_kap_kep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kap_kep.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	kh.add_child(_kap_kep)
	var kv := VBoxContainer.new()
	kv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kh.add_child(kv)
	_kap_nev = _cimke(kv, "", 20, false, true)
	_kap_szoveg = RichTextLabel.new()
	_kap_szoveg.bbcode_enabled = true
	_kap_szoveg.fit_content = true
	_kap_szoveg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kap_szoveg.add_theme_font_size_override("normal_font_size", 16)
	kv.add_child(_kap_szoveg)
	# lent jobbra: a lépések
	var ap := PanelContainer.new()
	ap.position = Vector2(532, 534)
	ap.size = Vector2(732, 176)
	k.add_child(ap)
	_akcio = VBoxContainer.new()
	_akcio.add_theme_constant_override("separation", 10)
	_akcio.alignment = BoxContainer.ALIGNMENT_CENTER
	ap.add_child(_akcio)
	# a kezdő állás
	_v_soron = int(a["soron"])
	var utolso: Dictionary = a["naplo"][maxi(_latott - 1, 0)] if _latott > 0 else a["naplo"].back()
	_tal.mutat(Szabaly.allas(utolso), [])
	_naplo_ir(Nyelv.t("n_kezdet") % [a["jatekosok"].size(), Szabaly.CEL], Rajz.ARANY)
	_frissit()


func _naplo_ir(s: String, szin := Color("eadbb8")) -> void:
	if _naplo:
		_naplo.append_text("[color=#%s]%s[/color]\n" % [szin.to_html(false), s])


func _frissit() -> void:
	if _tal == null or a.is_empty():
		return
	var vege := int(a["nyertes"]) >= 0
	# a soron lévőt csak akkor vesszük az állapotból, ha minden esemény lejátszódott: különben a hazavitt
	# kincs „(+N)”-je a következő játékos kártyáján villanna fel
	if not _anim and _latott >= a["naplo"].size():
		_v_soron = int(a["soron"])
	var max_pont := 0
	for j in a["jatekosok"]:
		max_pont = maxi(max_pont, int(j["pont"]))
	var aktiv: Array = a["aktiv"]
	for i in _hajok.size():
		var h: Hajo = _hajok[i]
		var j: Dictionary = a["jatekosok"][i]
		h.nev = str(j["nev"])
		h.kapitany = int(j["kapitany"])
		h.pont = int(j["pont"])
		h.hasznalt = bool(j["hasznalt"])
		h.gep = bool(j["gep"])
		h.soron = i == _v_soron and not vege
		h.kor_kincs = int(_tal.allas["kincs_db"]) if h.soron and not _hazavitt else 0
		# az animáció alatt a pont az esemény pillanatáig látszik (a hazavitt kincs akkor ugrik rá, amikor odaér)
		if _anim and _pont_kep.has(i):
			h.pont = int(_pont_kep[i])
		h.vezet = max_pont > 0 and int(j["pont"]) == max_pont
		h.kiesett = not i in aktiv
		h.queue_redraw()
	# az asztal címe
	if vege:
		_tal.cim = Nyelv.t("nyert") % _jnev(int(a["nyertes"]))
	else:
		_tal.cim = Nyelv.t("kore") % _jnev(_v_soron)
		if int(a["utolso_kor"]) >= 0:
			_tal.cim += "  ·  " + Nyelv.t("utolso_kor")
	_tal.queue_redraw()
	# a soron lévő kapitány
	var sj: Dictionary = a["jatekosok"][_v_soron]
	var kap := int(sj["kapitany"])
	_kap_kep.texture = Rajz.kapitany_kep(kap)
	_kap_nev.text = Nyelv.t("kapnev%d" % kap)
	var s := "[i]%s[/i]\n%s" % [Nyelv.t("kapjel%d" % kap), Nyelv.t("kap%d" % kap)]
	if sj["hasznalt"]:
		s += "\n[color=#a08a70]%s[/color]" % Nyelv.t("elhasznalva")
	elif not Szabaly.KEPESSEG_GOMB[kap]:
		s += "\n[color=#9fd27a]%s[/color]" % Nyelv.t("magatol")
	_kap_szoveg.text = s
	_ido.text = _ido_szoveg(float(a["ido"]))
	_kor_l.text = Nyelv.t("kor_n") % int(a["kor"])
	_akcio_frissit()


func _en_lepek() -> bool:
	if a.is_empty() or int(a["nyertes"]) >= 0 or _auto:
		return false
	var i := int(a["soron"])
	if mod == "helyi":
		return helyek[i]["tipus"] == "ember"
	return i == en


func _akcio_frissit() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	if int(a["nyertes"]) >= 0 or _oktato != null:   # oktató módban itt a felirat jelenik meg
		return
	var i := int(a["soron"])
	if not _en_lepek() or _anim:
		var l := _cimke(_akcio, Nyelv.t("varunk_ra") % _jnev(i) if not _anim or i != _v_soron else "…", 20)
		l.add_theme_color_override("font_color", Color("cdb88e"))
		return
	var fazis := str(a["fazis"])
	var kincs := int(a["kincs_db"])
	var elotte := ""
	if mod == "helyi" and _emberek().size() > 1:
		elotte = _jnev(i) + ": "
	if fazis == "dob":
		_cimke(_akcio, elotte + Nyelv.t("a_dob"), 19)
	else:
		_cimke(_akcio, elotte + Nyelv.t("a_dont") % [kincs, Szabaly.agyu_db(a), int(a["limit"])], 19)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	_akcio.add_child(h)
	var dob := _gomb(h, Nyelv.t("dobas") if fazis == "dob" else Nyelv.t("tovabb"), func(): _lepes_kuld({"t": "dob"}))
	dob.custom_minimum_size = Vector2(230, 52)
	dob.add_theme_stylebox_override("normal", _stilus(Color("4a3416"), Color("e2c06b")))
	if fazis == "dont":
		var haza := _gomb(h, Nyelv.t("haza") % kincs, func(): _lepes_kuld({"t": "haza"}))
		haza.custom_minimum_size = Vector2(230, 52)
		haza.add_theme_stylebox_override("normal", _stilus(Color("1f3a24"), Color("9fd27a")))
	if Szabaly.lehet_kepesseg(a, i):
		var kap := int(a["jatekosok"][i]["kapitany"])
		var kb := _gomb(_akcio, Nyelv.t("kepesseg_gomb") % Nyelv.t("kapjel%d" % kap), func(): _lepes_kuld({"t": "kepesseg"}))
		kb.tooltip_text = Nyelv.t("kap%d" % kap)
		kb.add_theme_color_override("font_color", Color("9fd27a"))


func _lepes_kuld(lm: Dictionary) -> void:
	if not _en_lepek() or _anim:
		return
	if mod == "vendeg":
		_kuldott_lepes = int(a["lepes"])
		_kuld_lepes(lm)
		for c in _akcio.get_children():
			c.queue_free()
		_cimke(_akcio, "…", 20)
	else:
		_lep(int(a["soron"]), lm)


func _lep(i: int, lm: Dictionary) -> void:
	if Szabaly.lep(a, i, lm) != "":
		return
	_mentes()
	if mod == "gazda":
		_allapot_kuld()
	_frissit()


## a naplóba írt mondat egy eseményről
func _naplo_esemeny(e: Dictionary) -> void:
	var ki := _jnev(int(e.get("ki", -1)))
	match str(e.get("t", "")):
		"kor":
			_naplo_ir(Nyelv.t("n_kor") % ki, Color("cdb88e"))
		"dobas":
			var db := [0, 0, 0]
			for d in e["dobas"]:
				db[int(d[1])] += 1
			_naplo_ir(Nyelv.t("n_dobas") % [ki, db[0], db[1], db[2]])
		"utantolt":
			_naplo_ir(Nyelv.t("n_utantolt"), Color("cdb88e"))
		"kepesseg":
			_naplo_ir(Nyelv.t("n_kepesseg") % [ki, Nyelv.t("kapjel%d" % int(e["k"]))], Color("9fd27a"))
		"sullyed":
			_naplo_ir(Nyelv.t("n_sullyed") % [ki, int(e["elveszett"])] + (Nyelv.t("n_ment") % int(e["ment"]) if int(e.get("ment", 0)) > 0 else ""), Color("ff8a6a"))
		"haza":
			_naplo_ir(Nyelv.t("n_haza") % [ki, int(e["db"]), int(e["pont"])], Color("f6d55c"))
		"utolso_kor":
			_naplo_ir(Nyelv.t("n_utolso_kor") % ki, Rajz.ARANY)
		"holtverseny":
			_naplo_ir(Nyelv.t("n_holtverseny") % ", ".join(Array(e["kik"]).map(func(x): return _jnev(int(x)))), Rajz.ARANY)
		"vege":
			_naplo_ir(Nyelv.t("nyert") % ki, Color("9fd27a"))


## egy esemény animálása
func _esemeny(e: Dictionary) -> void:
	var tempo := float(Adat.beall["tempo"])
	_naplo_esemeny(e)
	var al := Szabaly.allas(e)
	match str(e.get("t", "")):
		"kor":
			_v_soron = int(e["ki"])
			_hazavitt = false
			_tal.mutat(al, [])
			_frissit()
			Hang.szol("harang", 1.0, 0.0)
			await _var(0.45 / tempo)
		"dobas":
			Hang.szol("dob")
			await _tal.gurit(e["dobas"], 0.8 / tempo)
			var k := 0
			var talalat := 0
			for d in e["dobas"]:
				match int(d[1]):
					Szabaly.KINCS:
						Hang.szol("erme", 0.95 + 0.1 * k, 0.05 * k)
					Szabaly.AGYU:
						talalat += 1
				k += 1
			if talalat > 0:
				await _agyu_loves(talalat, tempo)
			_tal.mutat(al)
			_frissit()
			await _var(0.45 / tempo)
		"utantolt":
			_tal.mutat(al)
			Hang.szol("dob", 1.3)
			await _var(0.4 / tempo)
		"kepesseg":
			Hang.szol("kurt")
			var kap := int(e["k"])
			if e.has("dobas"):
				_tal.mutat(al, e["dobas"])
			else:
				_tal.mutat(al)
			_frissit()
			await _felirat(Nyelv.t("kapnev%d" % kap) + "\n" + Nyelv.t("kapjel%d" % kap), Color("9fd27a"), 1.6 / tempo)
		"sullyed":
			_tal.mutat(al)
			Hang.szol("agyu")
			Hang.szol("kudarc", 1.0, 0.25)
			_razkodas(_tal)
			await _felirat(Nyelv.t("elsullyedt_cim") % _jnev(int(e["ki"])), Color("ff6a4a"), 1.7 / tempo)
		"haza":
			# a kincs annál marad, aki hazavitte: az érmék az ő kártyájára repülnek, és ott jelenik meg a „+N”
			var ki := int(e["ki"])
			var db := int(e["db"])
			_v_soron = ki
			_hazavitt = false
			_pont_kep = {ki: int(e["pont"]) - db}
			_tal.mutat(al)
			_frissit()
			Hang.szol("siker")
			_felirat(Nyelv.t("haza_cim") % [_jnev(ki), db], Color("f6d55c"), 1.4 / tempo)
			await _erme_repul(ki, db, tempo)
			_hazavitt = true
			_pont_kep = {ki: int(e["pont"])}
			_frissit()
			await _plusz_kartyan(ki, db, tempo)
			_pont_kep = {}
		"utolso_kor":
			Hang.szol("harang", 0.8)
			await _felirat(Nyelv.t("utolso_kor_cim") % _jnev(int(e["ki"])), Rajz.ARANY, 2.2 / tempo)
		"holtverseny":
			Hang.szol("harang", 0.8)
			await _felirat(Nyelv.t("holtverseny_cim"), Rajz.ARANY, 2.0 / tempo)
	if _tal:
		_frissit()


## ágyúgolyó a dobásban: középre begördül egy nagy ágyú, és annyiszor lő, ahány találat jött (legfeljebb háromszor)
func _agyu_loves(db: int, tempo: float) -> void:
	var ag := Rajz.kep("ikon/agyu_nagy")
	var fu := Rajz.kep("ikon/fust")
	var golyo := Rajz.kep("ikon/agyugolyo")
	if ag == null:
		Hang.szol("agyu")
		return
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var sotet := ColorRect.new()
	sotet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sotet.color = Color(0, 0, 0, 0.0)
	sotet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(sotet)
	var agyu := TextureRect.new()
	agyu.texture = ag
	agyu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	agyu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	agyu.size = Vector2(420, 252)
	var cel := Vector2(300, 250)
	agyu.position = Vector2(-460, cel.y)
	c.add_child(agyu)
	var tw := create_tween().set_parallel()
	tw.tween_property(sotet, "color:a", 0.4, 0.3 / tempo)
	tw.tween_property(agyu, "position:x", cel.x, 0.35 / tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	var torok := cel + Vector2(agyu.size.x * 0.97, agyu.size.y * 0.2)   # a cső vége
	for n in mini(db, 3):
		Hang.szol("agyu", 1.0 + n * 0.06)
		# torkolattűz és füst
		if fu:
			var f := TextureRect.new()
			f.texture = fu
			f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
			f.size = Vector2(380, 270)
			f.pivot_offset = Vector2(0, f.size.y / 2)
			f.position = torok - Vector2(10, f.size.y / 2)
			f.scale = Vector2(0.25, 0.25)
			c.add_child(f)
			var tf := create_tween().set_parallel()
			tf.tween_property(f, "scale", Vector2(1.15, 1.15), 0.5 / tempo).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tf.tween_property(f, "position:x", f.position.x + 60, 1.0 / tempo)
			tf.tween_property(f, "modulate:a", 0.0, 0.9 / tempo).set_delay(0.25 / tempo)
			tf.chain().tween_callback(f.queue_free)
		# a kirepülő golyó
		if golyo:
			var g := TextureRect.new()
			g.texture = golyo
			g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
			g.size = Vector2(34, 46)
			g.position = torok - Vector2(0, 23)
			c.add_child(g)
			var tg := create_tween()
			tg.tween_property(g, "position", Vector2(1320, torok.y - 90), 0.3 / tempo)
			tg.tween_callback(g.queue_free)
		# hátrarúgás és rázkódás
		var tr := create_tween()
		tr.tween_property(agyu, "position:x", cel.x - 38, 0.06 / tempo)
		tr.tween_property(agyu, "position:x", cel.x, 0.3 / tempo).set_trans(Tween.TRANS_QUAD)
		if _kepernyo:
			_razkodas(_kepernyo)
		await _var(0.55 / tempo)
	await _var(0.35 / tempo)
	var tk := create_tween().set_parallel()
	tk.tween_property(agyu, "position:x", -460.0, 0.3 / tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tk.tween_property(sotet, "color:a", 0.0, 0.3 / tempo)
	await tk.finished
	c.queue_free()
	if _kepernyo:
		_kepernyo.position = Vector2.ZERO


func _var(mp: float) -> void:
	await get_tree().create_timer(maxf(mp, 0.01)).timeout


func _felirat(s: String, szin: Color, ido: float) -> void:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Rajz.cim_betu)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", szin)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.size = Vector2(1280, 160)
	l.position = Vector2(0, 280)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.6, 0.6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# sötét sáv a felirat mögött, hogy ne írjon rá a játéktérre (semmi ne lógjon egymásra)
	var sav := ColorRect.new()
	sav.color = Color(0.03, 0.02, 0.015, 0.82)
	sav.position = Vector2(0, 290)
	sav.size = Vector2(1280, 140)
	sav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tarto := Control.new()
	tarto.set_anchors_preset(Control.PRESET_FULL_RECT)
	tarto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tarto.modulate.a = 0.0
	tarto.add_child(sav)
	tarto.add_child(l)
	add_child(tarto)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tarto, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(maxf(ido - 0.6, 0.2))
	tw.chain().tween_property(tarto, "modulate:a", 0.0, 0.3)
	await tw.finished
	tarto.queue_free()


func _razkodas(c: Control) -> void:
	var p := c.position
	var tw := create_tween()
	for k in 6:
		tw.tween_property(c, "position", p + Vector2(randf_range(-8, 8), randf_range(-4, 4)), 0.04)
	tw.tween_property(c, "position", p, 0.05)


## a hazavitt kincs érméi ívben az asztalról a játékos kártyájára repülnek, csilingelve
func _erme_repul(ki: int, db: int, tempo: float) -> void:
	if ki < 0 or ki >= _hajok.size() or db <= 0:
		return
	var tex := Rajz.kep("ikon/erme")
	var cel_r: Rect2 = (_hajok[ki] as Control).get_global_rect()
	var cel := cel_r.position + Vector2(cel_r.size.x / 2, cel_r.size.y - 24) - global_position
	var tal_r := _tal.get_global_rect()
	var tarto := Control.new()
	tarto.set_anchors_preset(Control.PRESET_FULL_RECT)
	tarto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tarto)
	var n := mini(db, 8)
	var ido := 0.55 / tempo
	var utolso: Tween = null
	for k in n:
		var e: Control
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
			e = tr
		else:
			var cr := ColorRect.new()
			cr.color = Color("e8b923")
			e = cr
		e.size = Vector2(34, 34)
		e.pivot_offset = e.size / 2
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var start := tal_r.get_center() - global_position + Vector2(randf_range(-90, 90), randf_range(-30, 40))
		e.position = start - e.size / 2
		e.modulate.a = 0.0
		tarto.add_child(e)
		var csucs := Vector2((start.x + cel.x) / 2 + randf_range(-60, 60), minf(start.y, cel.y) - 80)
		var kesl := k * 0.08 / tempo
		var tw := create_tween()
		tw.tween_interval(kesl)
		tw.tween_property(e, "modulate:a", 1.0, 0.08)
		# íves pálya: másodfokú Bézier a kezdőpont, egy felső csúcs és a kártya között
		var repul := func(t: float) -> void:
			var p: Vector2 = start.lerp(csucs, t).lerp(csucs.lerp(cel, t), t)
			e.position = p - e.size / 2
			e.rotation = t * TAU * 1.5
			e.scale = Vector2.ONE * lerpf(1.15, 0.6, t)
		tw.tween_method(repul, 0.0, 1.0, ido).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Hang.szol("erme", 1.0 + 0.06 * k))
		tw.tween_property(e, "modulate:a", 0.0, 0.06)
		utolso = tw
	if utolso:
		await utolso.finished
	tarto.queue_free()


## a játékos kártyája fölött felugrik és elúszik a „+N” (ott, ahová a kincs került)
func _plusz_kartyan(ki: int, db: int, tempo: float) -> void:
	if ki < 0 or ki >= _hajok.size():
		return
	var h: Control = _hajok[ki]
	var r := h.get_global_rect()
	# a kártya röviden felvillan
	var tw0 := create_tween()
	tw0.tween_property(h, "modulate", Color(1.5, 1.35, 0.9), 0.12)
	tw0.tween_property(h, "modulate", Color.WHITE, 0.35)
	var l := Label.new()
	l.text = "+%d" % db
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Rajz.cim_betu)
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color("f6d55c"))
	l.add_theme_constant_override("outline_size", 9)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(r.size.x, 50)
	l.pivot_offset = l.size / 2
	l.position = Vector2(r.position.x, r.position.y + r.size.y * 0.35) - global_position
	l.scale = Vector2(0.4, 0.4)
	add_child(l)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 40, 0.9 / tempo).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	await tw.finished
	l.queue_free()


# ── Üzenetek (gyors mondatok) ─────────────────────────────

func _cset_kuld(k: int) -> void:
	var ki := en if mod != "helyi" else int(a["soron"])
	if mod == "helyi" and not _helyi_ember(ki):
		ki = _emberek()[0] if not _emberek().is_empty() else -1
	if ki < 0:
		return
	_cset_mutat(ki, k)
	if mod != "helyi":
		Halo.kuld({"t": "cset", "i": ki, "k": k})


func _cset_mutat(i: int, k: int) -> void:
	if i < 0 or not jatek_fut or k < 0 or k >= CSET_DB:
		return
	var s := Nyelv.t("cs%d" % k)
	_naplo_ir("[b]%s:[/b] „%s”" % [_jnev(i), s], Color("f6e7c4"))
	Hang.szol("kattint", 1.3)
	if i < _hajok.size():
		var b := Label.new()
		b.text = s
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color("2a1d12"))
		b.add_theme_stylebox_override("normal", _stilus(Color("f1e2bd"), Color("8a6a2a"), 10))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 150
		var h: Hajo = _hajok[i]
		b.position = h.global_position + Vector2(10, 120)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var tw := create_tween()
		tw.tween_property(b, "position:y", b.position.y - 14, 2.4)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.6).set_delay(1.8)
		tw.tween_callback(b.queue_free)


## a gépi játékosok néha megszólalnak (csak hangulat)
func _gep_beszel(i: int, lm: Dictionary) -> void:
	if randf() > 0.3:
		return
	var k := -1
	match str(lm.get("t", "")):
		"haza":
			k = 3 if int(a["kincs_db"]) >= 4 else -1
		"dob":
			k = 2 if Szabaly.agyu_db(a) >= int(a["limit"]) - 1 else -1
		"kepesseg":
			k = 5
	if k >= 0:
		_cset_mutat(i, k)
		if mod == "gazda":
			Halo.kuld({"t": "cset", "i": i, "k": k})


func _process(delta: float) -> void:
	if mod == "vendeg" and Halo.aktiv:
		_gazda_csend += delta
		if _gazda_csend > 30.0:
			_fomenu(Nyelv.t("h_gazda"))
			return
	if mod == "gazda" and Halo.aktiv:
		_el_t += delta
		if _el_t > 4.0:
			_el_t = 0.0
			Halo.kuld({"t": "el"})
			for h in helyek:
				if h["tipus"] in ["tavoli", "kiesett"]:
					var az := str(h["azon"])
					_latott_gazda[az] = float(_latott_gazda.get(az, 0.0)) + 4.0
					if h["tipus"] == "tavoli" and jatek_fut and float(_latott_gazda[az]) > 30.0:
						h["tipus"] = "kiesett"
						_naplo_ir(Nyelv.t("n_kiesett") % h["nev"], Color("ff8a6a"))
	if not jatek_fut or _tal == null:
		return
	if int(a["nyertes"]) < 0:
		a["ido"] = float(a["ido"]) + delta
		if _ido and Engine.get_process_frames() % 30 == 0:
			_ido.text = _ido_szoveg(float(a["ido"]))
	if _anim:
		return
	# új események animálása
	if _latott < a["naplo"].size():
		_anim = true
		_akcio_frissit()
		var e: Dictionary = a["naplo"][_latott]
		_latott += 1
		if _oktato != null:
			await _oktato.esemeny_elott(e)
		await _esemeny(e)
		_anim = false
		_frissit()
		return
	if _ujra_frissit:
		_ujra_frissit = false
		_frissit()
	if int(a["nyertes"]) >= 0:
		if not _vege_mutatva:
			_vege_mutatva = true
			_vege_kepernyo()
			if _oktato != null:
				_oktato.vege()
		return
	if mod == "vendeg":
		_auto_lepes(delta)
		return
	# gépi játékosok (emberi tempóban)
	for i in Szabaly.varunk(a):
		if _gepi(i):
			_gep_ido += delta
			var kell := (0.8 if str(a["fazis"]) == "dont" else 0.55) / float(Adat.beall["tempo"])
			if _gep_ido >= kell:
				_gep_ido = 0.0
				var lm := Szabaly.gep_lepes(a, i)
				if helyek[i]["tipus"] == "gep":
					_gep_beszel(i, lm)
				_lep(i, lm)
			return
	_gep_ido = 0.0


func _auto_lepes(delta: float) -> void:
	if not _auto or en < 0 or not en in Szabaly.varunk(a):
		return
	_gep_ido += delta
	if _gep_ido < 0.3 or _kuldott_lepes == int(a["lepes"]):
		return
	_gep_ido = 0.0
	_kuldott_lepes = int(a["lepes"])
	_kuld_lepes(Szabaly.gep_lepes(a, en))


func _vege_kepernyo() -> void:
	var gyoztes := int(a["nyertes"])
	var en_i: int = en if mod != "helyi" else (int(_emberek()[0]) if not _emberek().is_empty() else -1)
	var nyertem: bool = gyoztes == en_i or (mod == "helyi" and _helyi_ember(gyoztes))
	Hang.szol("gyozelem" if nyertem else "vereseg")
	if mod == "helyi":
		Adat.torol_mentes()
	Adat.meccs_vege(a, en_i)
	await _var(1.5)
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.6)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var v := _panel(f, 600)
	_cimke(v, Nyelv.t("nyert") % _jnev(gyoztes), 36, true, true).add_theme_color_override("font_color", Color("f6d55c"))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	v.add_child(g)
	var sorrend: Array = range(a["jatekosok"].size())
	sorrend.sort_custom(func(x, y): return int(a["jatekosok"][x]["pont"]) > int(a["jatekosok"][y]["pont"]))
	for i in sorrend:
		var j: Dictionary = a["jatekosok"][i]
		var l := _cimke(g, str(j["nev"]), 19, false)
		if i == gyoztes:
			l.add_theme_color_override("font_color", Color("f6d55c"))
		_cimke(g, Nyelv.t("kapnev%d" % int(j["kapitany"])), 17, false).add_theme_font_override("font", Rajz.dolt_betu)
		_cimke(g, Nyelv.t("pont_db") % int(j["pont"]), 19, false).add_theme_color_override("font_color", Rajz.ARANY)
	# zsákmány: ha ezen a gépen ülő ember nyert, elnyeri a második helyezett kapitányának hajóját
	var helyi_nyert: bool = (mod == "helyi" and _helyi_ember(gyoztes)) or (mod != "helyi" and gyoztes == en)
	if helyi_nyert and a["jatekosok"].size() > 1:
		var masodik := -1
		for i in sorrend:
			if int(i) != gyoztes:
				masodik = int(i)
				break
		var kap := int(a["jatekosok"][masodik]["kapitany"])
		var hanyszor := Adat.zsakmany(kap)
		var zh := HBoxContainer.new()
		zh.alignment = BoxContainer.ALIGNMENT_CENTER
		zh.add_theme_constant_override("separation", 12)
		v.add_child(zh)
		var hk := TextureRect.new()
		hk.texture = Rajz.kep("hajo/%d" % kap)
		hk.custom_minimum_size = Vector2(110, 80)
		hk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		zh.add_child(hk)
		var zs := Nyelv.t("zsakmany") % [_jnev(masodik), Nyelv.t("hajonev%d" % kap)]
		if hanyszor > 1:
			zs += "\n" + Nyelv.t("zsakmany_mar") % hanyszor
		var zl := _cimke(zh, zs, 18, false)
		zl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		zl.custom_minimum_size.x = 400
		zl.add_theme_color_override("font_color", Color("f6d55c"))
		Hang.szol("siker", 1.0, 0.3)
	_cimke(v, Nyelv.t("jatekido") % _ido_szoveg(float(a["ido"])), 16)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if mod != "vendeg":
		_gomb(h, Nyelv.t("ujra"), func():
			f.queue_free()
			_indit_uj())
	_gomb(h, Nyelv.t("fomenu"), _fomenu)


func _szunet_menu() -> void:
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.7)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var v := _panel(f, 420)
	_cimke(v, Nyelv.t("szunet"), 30, true, true)
	_gomb(v, Nyelv.t("folytat"), func(): f.queue_free())
	_gomb(v, Nyelv.t("szabaly"), func():
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, 0.85)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(r)
		var v2 := _panel(r, 900)
		_szabaly_szoveg_panel(v2, 560)
		_gomb(v2, Nyelv.t("vissza"), func(): r.queue_free()))
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero(); Adat.ment_beall())
	var hs := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), hs)
	hs.value_changed.connect(func(x): Adat.beall["hang"] = x; Adat.ment_beall())
	_gomb(v, Nyelv.t("ment_kilep") if mod == "helyi" else Nyelv.t("kilep_jatek"), func():
		_mentes()
		f.queue_free()
		_fomenu())


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE and jatek_fut:
		_szunet_menu()


# ── Fejlesztői segédek ─────────────────────────────────────

## --kep=fajl.png [--asztal] [--lepes=N]: képernyőkép a menüről vagy egy félig lejátszott asztalról
func _kepernyokep(fajl: String, args: PackedStringArray) -> void:
	Adat.mappa = "user://proba_"
	if "--asztal" in args:
		var lepes := 12
		for p in args:
			if p.begins_with("--lepes="):
				lepes = int(p.trim_prefix("--lepes="))
		mod = "helyi"
		helyek = [{"tipus": "ember", "nev": "Játékos", "azon": ""}]
		for n in 3:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": ""})
		seed(77)
		_indit_uj()
		var x := 0
		var sajat := "--sajat" in args    # addig megy, amíg az ember (0.) döntéshez nem ér
		while (x < lepes or (sajat and (int(a["soron"]) != 0 or str(a["fazis"]) != "dont"))) and int(a["nyertes"]) < 0 and x < 2000:
			var v := Szabaly.varunk(a)
			if v.is_empty():
				break
			Szabaly.lep(a, v[0], Szabaly.gep_lepes(a, v[0]))
			x += 1
		_latott = a["naplo"].size()
		var ut: Dictionary = a["naplo"].back()
		_tal.mutat(Szabaly.allas(ut), ut.get("dobas", []))
		_frissit()
		if "--haza" in args and int(a["soron"]) == 0 and str(a["fazis"]) == "dont":
			_lep(0, {"t": "haza"})    # próba: a hazavitt kincs animációja (filmre vehető)
	elif "--flotta" in args:
		Adat.flotta = {"0": 1, "2": 3, "5": 1}
		_flotta_menu()
	elif "--szabaly" in args:
		_szabaly_menu()
	elif "--uj" in args:
		_uj_jatek_menu()
	else:
		_fomenu()
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png(fajl)
	get_tree().quit()


## --oktato=hu|en|de: felirattal magyarázott, gép által végigjátszott játszma (oktatóvideóhoz)
func _oktato_mod(ny: String) -> void:
	Adat.mappa = "user://oktato_"
	Nyelv.aktualis = ny if ny in Nyelv.NYELVEK else "hu"
	Adat.beall["tempo"] = 0.8
	_fomenu()
	_oktato = load("res://scripts/oktato.gd").new(self, Nyelv.aktualis)
	add_child(_oktato)
	_oktato.indit()


func indit_oktato(nev: String) -> void:
	mod = "helyi"
	_auto = true
	helyek = [{"tipus": "ember", "nev": nev, "azon": ""}]
	for n in 2:
		helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": ""})
	seed(20261130)
	_indit_uj()


## --proba-gazda=KOD / --proba-vendeg=KOD (--jelzo=ws://127.0.0.1:27031): két példány önjáró online meccse
func _halo_proba(kod: String, gazda: bool) -> void:
	Adat.mappa = "user://proba_%s_" % ("g" if gazda else "v")
	Adat.beall["azon"] = "proba_" + ("g" if gazda else "v")
	Adat.beall["nev"] = "Gazda" if gazda else "Vendeg"
	Adat.beall["tempo"] = 3.0
	_auto = true
	if gazda:
		await _szoba_nyit(kod)
		while helyek.size() < 2 or not bool(helyek[1].get("kulcs", false)):
			await get_tree().create_timer(0.5).timeout
		for n in 2:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": "", "kulcs": true})
		_indit_uj()
	else:
		await get_tree().create_timer(2.0).timeout
		_csatlakozas(kod)
	var t := 0.0
	while t < 240.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if jatek_fut and int(a.get("nyertes", -1)) >= 0 and not _anim and _latott >= a["naplo"].size():
			break
	var pontok: Array = a.get("jatekosok", []).map(func(j): return int(j["pont"]))
	print("[proba] ", "gazda" if gazda else "vendeg", " vege: nyertes=", a.get("nyertes", "?"), " lepes=", a.get("lepes", -1),
		" pontok=", pontok, " en=", en)
	get_tree().quit()
