class_name Szabaly
extends RefCounted
## RUMOS KOCKA – a teljes szabály és a gépi játékos (felület nélkül).
##
## Kalózos „szerencsét próbálsz?” kockajáték 2–6 játékosnak. A pohárban 13 kocka van: 6 zöld kereskedőhajó,
## 4 sárga fregatt, 3 piros hadihajó. A lapok: kincs (aranyérme), hullám, ágyúgolyó.
## A körödben mindig 3 kockával dobsz (a hullámos kockákat újra, a hiányzót a pohárból húzod).
## A kincs és az ágyúgolyó félrekerül. Ha a körben 3 ágyúgolyó gyűlt össze, a hajód elsüllyed, és a kör
## kincse elvész. Minden dobás után dönthetsz: dobsz tovább, vagy hazaviszed a kincset.
## Aki elsőként gyűjt 13 kincset, kiváltja az utolsó kört (mindenki sorra kerül még egyszer); a legtöbb kincs nyer,
## holtversenynél az érintettek még egy-egy kört játszanak.
## Mindenkinek van egy kapitánya, akinek a képessége a játékban egyszer használható.
##
## Az állapot egyetlen JSON-ba írható szótár (mentés, online küldés); a véletlen is benne van.

enum { ZOLD, SARGA, PIROS }
enum { KINCS, HULLAM, AGYU }
enum { BORS, ROZI, HENRIK, AGATA, TEODOR, PAL }

const MIN_JATEKOS := 2
const MAX_JATEKOS := 6
const CEL := 13
const KEZBEN := 3
const KAPITANY_DB := 6
## a kockák lapjai színenként (6 lap)
const LAPOK := [[KINCS, KINCS, KINCS, HULLAM, HULLAM, AGYU],
	[KINCS, KINCS, HULLAM, HULLAM, AGYU, AGYU],
	[KINCS, HULLAM, HULLAM, AGYU, AGYU, AGYU]]
const POHAR_ALAP := [ZOLD, ZOLD, ZOLD, ZOLD, ZOLD, ZOLD, SARGA, SARGA, SARGA, SARGA, PIROS, PIROS, PIROS]
## a kapitányok neme (a gépi kalózok ehhez illő nevet kapnak): Bors, Rozi, Henrik, Agáta, Teodor, Pál
const KAPITANY_NO := [false, true, false, true, false, false]
## melyik képességet kell gombbal elindítani (a többi magától hat)
const KEPESSEG_GOMB := [false, true, true, false, true, true]


# ── Véletlen (az állapotban, hogy a mentés és a háló is pontos legyen) ──

static func _r(a: Dictionary, n: int) -> int:
	var s := (int(a["rng"]) * 1103515245 + 12345) % 2147483648
	a["rng"] = s
	return (s >> 8) % maxi(n, 1)


static func uj(jatekosok: Array, mag: int) -> Dictionary:
	var n := jatekosok.size()
	var a := {"rng": posmod(mag, 2147483647) + 1, "jatekosok": [], "soron": 0, "fazis": "dob",
		"pohar": [], "kez": [], "kincs": [], "kincs_db": 0, "agyu": [], "utolso": [], "dobas_db": 0,
		"limit": 3, "papagaj": false, "utolso_kor": -1, "aktiv": [], "kor": 1, "nyertes": -1, "ok": "",
		"naplo": [], "lepes": 0, "ido": 0.0}
	# a választott kapitányok (ha valaki választott), a többieknek a maradékból sorsolunk
	var foglalt := {}
	for j in jatekosok:
		var k := int(j.get("kapitany", -1))
		if k >= 0 and k < KAPITANY_DB and not foglalt.has(k):
			foglalt[k] = true
	var maradek: Array = range(KAPITANY_DB).filter(func(k): return not foglalt.has(k))
	for i in range(maradek.size() - 1, 0, -1):
		var k := _r(a, i + 1)
		var t: int = maradek[i]
		maradek[i] = maradek[k]
		maradek[k] = t
	var kiosztva := {}
	for i in n:
		var k := int(jatekosok[i].get("kapitany", -1))
		if k < 0 or k >= KAPITANY_DB or kiosztva.has(k):
			k = int(maradek.pop_front()) if not maradek.is_empty() else i % KAPITANY_DB
		kiosztva[k] = true
		a["jatekosok"].append({"nev": str(jatekosok[i].get("nev", "?")), "gep": bool(jatekosok[i].get("gep", false)),
			"kapitany": k, "pont": 0, "hasznalt": false})
		a["aktiv"].append(i)
	a["soron"] = _r(a, n)
	_naplo(a, {"t": "kezdet", "ki": a["soron"]})
	_kor_kezd(a)
	return a


static func _naplo(a: Dictionary, e: Dictionary) -> void:
	e["n"] = a["naplo"].size()
	# a kör állása az esemény pillanatában: ebből rajzol a felület (az állapot közben már továbbléphetett)
	e["allas"] = {"pohar": a["pohar"].duplicate(), "kez": a["kez"].duplicate(), "kincs": a["kincs"].duplicate(),
		"kincs_db": int(a["kincs_db"]), "agyu": a["agyu"].duplicate(), "limit": int(a["limit"]), "papagaj": bool(a["papagaj"])}
	a["naplo"].append(e)


## egy esemény állás-pillanatképe számokká alakítva (JSON után)
static func allas(e: Dictionary) -> Dictionary:
	var s: Dictionary = e.get("allas", {})
	var r := {"kincs_db": int(s.get("kincs_db", 0)), "limit": int(s.get("limit", 3)), "papagaj": bool(s.get("papagaj", false))}
	for k in ["pohar", "kez", "kincs", "agyu"]:
		r[k] = Array(s.get(k, [])).map(func(x): return int(x))
	return r


## JSON után (mentés, háló) a számok lebegőpontosak lesznek: visszaalakítjuk
static func normalizal(a: Dictionary) -> Dictionary:
	for k in ["rng", "soron", "kincs_db", "dobas_db", "limit", "utolso_kor", "kor", "nyertes", "lepes"]:
		a[k] = int(a.get(k, 0))
	for k in ["pohar", "kez", "kincs", "agyu", "aktiv"]:
		a[k] = Array(a.get(k, [])).map(func(x): return int(x))
	a["utolso"] = Array(a.get("utolso", [])).map(func(x): return [int(x[0]), int(x[1])])
	a["papagaj"] = bool(a.get("papagaj", false))
	a["ido"] = float(a.get("ido", 0.0))
	for j in a["jatekosok"]:
		j["kapitany"] = int(j["kapitany"])
		j["pont"] = int(j["pont"])
		j["hasznalt"] = bool(j["hasznalt"])
		j["gep"] = bool(j["gep"])
	for e in a["naplo"]:
		for k in ["n", "ki", "db", "pont", "k", "ment", "elveszett"]:
			if e.has(k):
				e[k] = int(e[k])
		if e.has("dobas"):
			e["dobas"] = Array(e["dobas"]).map(func(x): return [int(x[0]), int(x[1])])
		if e.has("kik"):
			e["kik"] = Array(e["kik"]).map(func(x): return int(x))
	return a


static func varunk(a: Dictionary) -> Array:
	if str(a["fazis"]) in ["dob", "dont"]:
		return [int(a["soron"])]
	return []


static func agyu_db(a: Dictionary) -> int:
	return a["agyu"].size()


static func lehet_kepesseg(a: Dictionary, i: int) -> bool:
	if i != int(a["soron"]) or int(a["nyertes"]) >= 0:
		return false
	var j: Dictionary = a["jatekosok"][i]
	if j["hasznalt"]:
		return false
	var fazis := str(a["fazis"])
	match int(j["kapitany"]):
		ROZI, PAL:
			return fazis == "dob" and int(a["dobas_db"]) == 0
		HENRIK:
			return fazis == "dont" and _van_lap(a["utolso"], HULLAM)
		TEODOR:
			return fazis == "dont" and _van_lap(a["utolso"], AGYU)
	return false


static func _van_lap(dobas: Array, lap: int) -> bool:
	for d in dobas:
		if int(d[1]) == lap:
			return true
	return false


## egy lépés; hibánál a hiba kódja, különben ""
static func lep(a: Dictionary, i: int, m: Dictionary) -> String:
	if int(a["nyertes"]) >= 0:
		return "vege"
	if i != int(a["soron"]):
		return "nem_te"
	var fazis := str(a["fazis"])
	match str(m.get("t", "")):
		"dob":
			if not fazis in ["dob", "dont"]:
				return "rossz"
			_dobas(a)
		"haza":
			if fazis != "dont":
				return "rossz"
			_haza(a)
		"kepesseg":
			if not lehet_kepesseg(a, i):
				return "nem_lehet"
			_kepesseg(a, i)
		_:
			return "ismeretlen"
	a["lepes"] = int(a["lepes"]) + 1
	return ""


static func _kor_kezd(a: Dictionary) -> void:
	a["pohar"] = POHAR_ALAP.duplicate()
	a["kez"] = []
	a["kincs"] = []
	a["kincs_db"] = 0
	a["agyu"] = []
	a["utolso"] = []
	a["dobas_db"] = 0
	a["limit"] = 3
	a["papagaj"] = false
	a["fazis"] = "dob"
	_naplo(a, {"t": "kor", "ki": int(a["soron"])})


## 3 kockára egészítjük ki a kezet a pohárból; ha kifogyott, a kör kincses kockái visszakerülnek (a számuk megmarad)
static func _huz(a: Dictionary) -> void:
	while a["kez"].size() < KEZBEN:
		if a["pohar"].is_empty():
			if a["kincs"].is_empty():
				break
			a["pohar"] = a["kincs"].duplicate()
			a["kincs"] = []
			_naplo(a, {"t": "utantolt", "ki": int(a["soron"])})
		var idx := -1
		if a["papagaj"]:
			var zoldek: Array = []
			for k in a["pohar"].size():
				if int(a["pohar"][k]) == ZOLD:
					zoldek.append(k)
			if not zoldek.is_empty():
				idx = zoldek[_r(a, zoldek.size())]
		if idx < 0:
			idx = _r(a, a["pohar"].size())
		a["kez"].append(int(a["pohar"].pop_at(idx)))


static func _dob_egyet(a: Dictionary, szin: int) -> int:
	return int(LAPOK[szin][_r(a, 6)])


static func _elhelyez(a: Dictionary, szin: int, lap: int, kez: Array) -> void:
	match lap:
		KINCS:
			a["kincs"].append(szin)
			a["kincs_db"] = int(a["kincs_db"]) + 1
		HULLAM:
			kez.append(szin)
		_:
			a["agyu"].append(szin)


static func _dobas(a: Dictionary) -> void:
	_huz(a)
	var dobas: Array = []
	var uj_kez: Array = []
	for sz in a["kez"]:
		var lap := _dob_egyet(a, int(sz))
		dobas.append([int(sz), lap])
		_elhelyez(a, int(sz), lap, uj_kez)
	a["kez"] = uj_kez
	a["utolso"] = dobas
	a["dobas_db"] = int(a["dobas_db"]) + 1
	_naplo(a, {"t": "dobas", "ki": int(a["soron"]), "dobas": dobas.duplicate(true)})
	if not _sullyed_e(a):
		a["fazis"] = "dont"


## ha összegyűlt a végzetes ágyúgolyó-szám: Agáta elháríthat, Bors kimentheti a kincs felét, különben vége a körnek
static func _sullyed_e(a: Dictionary) -> bool:
	var i := int(a["soron"])
	var j: Dictionary = a["jatekosok"][i]
	if agyu_db(a) >= int(a["limit"]) and int(j["kapitany"]) == AGATA and not j["hasznalt"]:
		j["hasznalt"] = true
		a["pohar"].append(int(a["agyu"].pop_back()))
		_naplo(a, {"t": "kepesseg", "ki": i, "k": AGATA})
	if agyu_db(a) < int(a["limit"]):
		return false
	var ment := 0
	if int(j["kapitany"]) == BORS and not j["hasznalt"]:
		j["hasznalt"] = true
		ment = (int(a["kincs_db"]) + 1) / 2
		_naplo(a, {"t": "kepesseg", "ki": i, "k": BORS, "ment": ment})
	j["pont"] = int(j["pont"]) + ment
	_naplo(a, {"t": "sullyed", "ki": i, "elveszett": int(a["kincs_db"]) - ment, "ment": ment, "pont": j["pont"]})
	_kor_vege(a)
	return true


static func _haza(a: Dictionary) -> void:
	var i := int(a["soron"])
	var j: Dictionary = a["jatekosok"][i]
	j["pont"] = int(j["pont"]) + int(a["kincs_db"])
	_naplo(a, {"t": "haza", "ki": i, "db": int(a["kincs_db"]), "pont": j["pont"]})
	if int(j["pont"]) >= CEL and int(a["utolso_kor"]) < 0:
		a["utolso_kor"] = i
		_naplo(a, {"t": "utolso_kor", "ki": i})
	_kor_vege(a)


static func _kepesseg(a: Dictionary, i: int) -> void:
	var j: Dictionary = a["jatekosok"][i]
	j["hasznalt"] = true
	var k := int(j["kapitany"])
	match k:
		ROZI:
			a["limit"] = 4
		PAL:
			a["papagaj"] = true
		HENRIK:
			# az utolsó dobás hullámai kincsek lesznek
			for d in a["utolso"]:
				if int(d[1]) == HULLAM:
					a["kez"].erase(int(d[0]))
					a["kincs"].append(int(d[0]))
					a["kincs_db"] = int(a["kincs_db"]) + 1
					d[1] = KINCS
		TEODOR:
			# az utolsó dobás ágyúgolyóit újradobja
			var uj_kez: Array = a["kez"].duplicate()
			for d in a["utolso"]:
				if int(d[1]) == AGYU:
					var hely: int = a["agyu"].rfind(int(d[0]))
					if hely >= 0:
						a["agyu"].remove_at(hely)
					var lap := _dob_egyet(a, int(d[0]))
					d[1] = lap
					_elhelyez(a, int(d[0]), lap, uj_kez)
			a["kez"] = uj_kez
	_naplo(a, {"t": "kepesseg", "ki": i, "k": k, "dobas": a["utolso"].duplicate(true)})


static func _kovetkezo(a: Dictionary, i: int) -> int:
	var akt: Array = a["aktiv"]
	var hol := akt.find(i)
	return int(akt[(hol + 1) % akt.size()])


static func _kor_vege(a: Dictionary) -> void:
	var kov := _kovetkezo(a, int(a["soron"]))
	if int(a["utolso_kor"]) >= 0 and kov == int(a["utolso_kor"]):
		_jatek_vege_e(a)
		return
	if kov == int(a["aktiv"][0]):
		a["kor"] = int(a["kor"]) + 1
	a["soron"] = kov
	_kor_kezd(a)


static func _jatek_vege_e(a: Dictionary) -> void:
	var max_pont := -1
	for i in a["aktiv"]:
		max_pont = maxi(max_pont, int(a["jatekosok"][i]["pont"]))
	var elsok: Array = []
	for i in a["aktiv"]:
		if int(a["jatekosok"][i]["pont"]) == max_pont:
			elsok.append(int(i))
	if elsok.size() == 1:
		a["nyertes"] = elsok[0]
		a["fazis"] = "vege"
		_naplo(a, {"t": "vege", "ki": elsok[0], "pont": max_pont})
		return
	# holtverseny: az érintettek még egy-egy kört játszanak
	a["aktiv"] = elsok
	a["utolso_kor"] = elsok[0]
	a["soron"] = elsok[0]
	_naplo(a, {"t": "holtverseny", "kik": elsok.duplicate()})
	_kor_kezd(a)


# ── Gépi játékos ───────────────────────────────────────────

## a gép döntése (az állapotot nem változtatja; a véletlent a lépésszámból veszi, hogy ne fogyassza a játékét)
static func gep_lepes(a: Dictionary, i: int) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	var fazis := str(a["fazis"])
	var kocka := (int(a["lepes"]) * 7 + i * 13 + int(a["kor"]) * 3) % 10   # 0..9, „kockadobás” a döntéshez
	var vezet := 0
	for k in a["jatekosok"].size():
		if k != i:
			vezet = maxi(vezet, int(a["jatekosok"][k]["pont"]))
	var pont := int(j["pont"])
	var kincs := int(a["kincs_db"])
	if fazis == "dob":
		if lehet_kepesseg(a, i):
			var kap := int(j["kapitany"])
			# Rozi és Pál: ha lemaradt, vagy már a játék közepén jár
			if (kap == ROZI or kap == PAL) and (vezet - pont >= 4 or int(a["kor"]) >= 3 or int(a["utolso_kor"]) >= 0 or kocka < 2):
				return {"t": "kepesseg"}
		return {"t": "dob"}
	# döntés dobás után
	if lehet_kepesseg(a, i):
		var kap := int(j["kapitany"])
		var hullam := 0
		var agyu := 0
		for d in a["utolso"]:
			hullam += 1 if int(d[1]) == HULLAM else 0
			agyu += 1 if int(d[1]) == AGYU else 0
		if kap == HENRIK and (hullam >= 2 or (hullam >= 1 and agyu_db(a) >= int(a["limit"]) - 1)):
			return {"t": "kepesseg"}
		if kap == TEODOR and agyu >= 1 and agyu_db(a) >= int(a["limit"]) - 1:
			return {"t": "kepesseg"}
	var maradt := int(a["limit"]) - agyu_db(a)    # ennyi ágyúgolyó fér még bele
	# utolsó kör: ha így nem érnénk utol a vezetőt, nincs mit veszíteni
	if int(a["utolso_kor"]) >= 0 and i != int(a["utolso_kor"]):
		return {"t": "haza"} if pont + kincs > vezet else {"t": "dob"}
	if pont + kincs >= CEL:
		return {"t": "haza"}
	# a kézben lévő piros (veszélyes) kockák növelik a kockázatot
	var piros := 0
	for sz in a["kez"]:
		piros += 1 if int(sz) == PIROS else 0
	if maradt <= 1:
		return {"t": "haza"} if kincs >= 1 else {"t": "dob"}
	var hatar := 4 - piros + (1 if kocka >= 7 else 0) if maradt == 2 else 7 + (1 if kocka >= 6 else 0)
	return {"t": "haza"} if kincs >= hatar else {"t": "dob"}
