class_name Tal
extends Control
## A középső asztal: bal oldalt a pohár (a még benne lévő kockák színenként) és a kézben maradt hullámos kockák,
## középen a mostani dobás (gurulás közben pörögnek), alatta a kör kincse és az ágyúgolyók a süllyedési határig.

const DOB_MERET := 92.0

var cim := ""
var allas := {"pohar": Szabaly.POHAR_ALAP.duplicate(), "kez": [], "kincs": [], "kincs_db": 0, "agyu": [], "limit": 3, "papagaj": false}
var dobas: Array = []            # [[szin, lap], ...] a középen látszó kockák
var gurul := false
var _forgas: Array = []
var _eltol: Array = []
var _villog := 0.0
var _t := 0.0


func _process(delta: float) -> void:
	if gurul:
		_t += delta
		if _t > 0.06:
			_t = 0.0
			for k in dobas.size():
				dobas[k][1] = randi() % 3
				_forgas[k] = randf_range(-0.6, 0.6)
				_eltol[k] = Vector2(randf_range(-14, 14), randf_range(-12, 12))
			queue_redraw()
	if _villog > 0.0:
		_villog = maxf(_villog - delta, 0.0)
		queue_redraw()


## gurulás animáció, a végén a valódi lapok
func gurit(uj: Array, ido: float) -> void:
	dobas = uj.map(func(d): return [int(d[0]), randi() % 3])
	_forgas = dobas.map(func(_d): return 0.0)
	_eltol = dobas.map(func(_d): return Vector2.ZERO)
	gurul = true
	await get_tree().create_timer(maxf(ido, 0.05)).timeout
	gurul = false
	dobas = uj.map(func(d): return [int(d[0]), int(d[1])])
	_forgas = dobas.map(func(_d): return randf_range(-0.12, 0.12))
	_eltol = dobas.map(func(_d): return Vector2.ZERO)
	_villog = 0.5
	queue_redraw()


func mutat(uj_allas: Dictionary, uj_dobas = null) -> void:
	allas = uj_allas
	if uj_dobas != null:
		dobas = Array(uj_dobas).map(func(d): return [int(d[0]), int(d[1])])
		_forgas = dobas.map(func(_d): return randf_range(-0.12, 0.12))
		_eltol = dobas.map(func(_d): return Vector2.ZERO)
	queue_redraw()


func _db(lista: Array, szin: int) -> int:
	var n := 0
	for x in lista:
		n += 1 if int(x) == szin else 0
	return n


func _draw() -> void:
	Rajz.betuk()
	# ── bal: a pohár ──
	var bal := Rect2(0, 0, 270, size.y)
	_doboz(bal)
	Rajz.szoveg(self, Vector2(0, 30), Nyelv.t("pohar"), 20, Rajz.ARANY, bal.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	Rajz.pohar(self, Vector2(70, 100), 42)
	var pohar: Array = allas["pohar"]
	for sz in 3:
		var y := 62.0 + sz * 34
		Rajz.kocka(self, Vector2(150, y), 26, sz, -1)
		Rajz.szoveg(self, Vector2(170, y + 8), "× %d" % _db(pohar, sz), 20, Color("f1e2bd"), -1, HORIZONTAL_ALIGNMENT_LEFT)
	Rajz.szoveg(self, Vector2(0, 186), Nyelv.t("kezben"), 16, Color("cdb88e"), bal.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.dolt_betu)
	var kez: Array = allas["kez"]
	for k in kez.size():
		Rajz.kocka(self, Vector2(135 + (k - (kez.size() - 1) / 2.0) * 44, 226), 36, int(kez[k]), Szabaly.HULLAM)
	if bool(allas.get("papagaj", false)):
		Rajz.szoveg(self, Vector2(0, 280), Nyelv.t("papagaj_aktiv"), 15, Color("9fd27a"), bal.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.dolt_betu)
	if int(allas["limit"]) > 3:
		Rajz.szoveg(self, Vector2(0, 302), Nyelv.t("deszka_aktiv"), 15, Color("9fd27a"), bal.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.dolt_betu)
	# ── közép: a dobás ──
	var kozep := Rect2(286, 0, size.x - 286, size.y)
	_doboz(kozep)
	Rajz.szoveg(self, Vector2(kozep.position.x, 30), cim, 20, Rajz.ARANY, kozep.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	var kx := kozep.position.x + kozep.size.x / 2.0
	for k in dobas.size():
		var eltol: Vector2 = _eltol[k] if k < _eltol.size() else Vector2.ZERO
		var p := Vector2(kx + (k - (dobas.size() - 1) / 2.0) * 128, 112) + eltol
		var forg: float = _forgas[k] if k < _forgas.size() else 0.0
		if _villog > 0.0 and not gurul:
			draw_circle(p, DOB_MERET * 0.75, Color(1, 0.85, 0.4, _villog * 0.35))
		Rajz.kocka(self, p, DOB_MERET, int(dobas[k][0]), int(dobas[k][1]), forg)
	# kincs sor
	var y1 := 212.0
	Rajz.erme(self, Vector2(kozep.position.x + 34, y1), 15)
	Rajz.szoveg(self, Vector2(kozep.position.x + 56, y1 + 9), Nyelv.t("kor_kincs") % int(allas["kincs_db"]), 20,
		Color("f6d55c"), -1, HORIZONTAL_ALIGNMENT_LEFT, Rajz.cim_betu)
	var kincs: Array = allas["kincs"]
	for k in kincs.size():
		Rajz.kocka(self, Vector2(kozep.position.x + 250 + k * 34, y1), 28, int(kincs[k]), Szabaly.KINCS)
	# ágyúgolyó sor: a határig üres helyek
	var y2 := 270.0
	Rajz.agyugolyo(self, Vector2(kozep.position.x + 34, y2), 14)
	var agyu: Array = allas["agyu"]
	var limit := int(allas["limit"])
	Rajz.szoveg(self, Vector2(kozep.position.x + 56, y2 + 9), Nyelv.t("agyu_sor") % [agyu.size(), limit], 20,
		Color("ff8a6a") if agyu.size() >= limit - 1 else Color("f1e2bd"), -1, HORIZONTAL_ALIGNMENT_LEFT, Rajz.cim_betu)
	for k in maxi(limit, agyu.size()):
		var p := Vector2(kozep.position.x + 250 + k * 46, y2)
		if k < agyu.size():
			Rajz.kocka(self, p, 34, int(agyu[k]), Szabaly.AGYU)
		else:
			draw_arc(p, 15, 0, TAU, 20, Color(0.6, 0.5, 0.4, 0.6), 2.0, true)
	if agyu.size() >= limit:
		Rajz.szoveg(self, Vector2(kozep.position.x, size.y - 12), Nyelv.t("elsullyedt"), 18, Color("ff6a4a"), kozep.size.x,
			HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)


func _doboz(r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.035, 0.82)
	sb.border_color = Rajz.ARANY_SOT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	draw_style_box(sb, r)
