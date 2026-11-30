extends SceneTree
## Gyors szabályteszt (a kiadás előtt is lefut):  godot --headless --path . -s res://tests/teszt.gd

var hibak := 0


func _ellenoriz(feltetel: bool, mi: String) -> void:
	if not feltetel:
		hibak += 1
		print("HIBA: ", mi)


func _uj(n: int, mag: int) -> Dictionary:
	var jk: Array = []
	for i in n:
		jk.append({"nev": "J%d" % i, "gep": true})
	return Szabaly.uj(jk, mag)


func _initialize() -> void:
	# kiosztás: különböző kapitányok, teli pohár
	for n in range(Szabaly.MIN_JATEKOS, Szabaly.MAX_JATEKOS + 1):
		var a := _uj(n, 1234 + n)
		var kap := {}
		for j in a["jatekosok"]:
			kap[int(j["kapitany"])] = true
		_ellenoriz(kap.size() == n, "különböző kapitányok %d főnél" % n)
		_ellenoriz(a["pohar"].size() == 13, "13 kocka a pohárban")
	# a kockák lapjai: 6 lap, a zöld a legjobb, a piros a legrosszabb
	for sz in 3:
		_ellenoriz(Szabaly.LAPOK[sz].size() == 6, "6 lap")
	_ellenoriz(Szabaly.LAPOK[0].count(Szabaly.KINCS) > Szabaly.LAPOK[2].count(Szabaly.KINCS), "zöld több kincs")
	# szabálytalan lépések
	var a := _uj(3, 99)
	var s := int(a["soron"])
	var masik := (s + 1) % 3
	_ellenoriz(Szabaly.lep(a, masik, {"t": "dob"}) == "nem_te", "nem soron lévő nem dobhat")
	_ellenoriz(Szabaly.lep(a, s, {"t": "haza"}) == "rossz", "dobás előtt nem lehet hazavinni")
	# sok teljes gépi meccs: a szabály ép marad
	var dontetlen := 0
	var kap_nyer := [0, 0, 0, 0, 0, 0]
	var kap_db := [0, 0, 0, 0, 0, 0]
	for m in 400:
		var b := _uj(2 + m % 5, 7000 + m)
		var lepes := 0
		while int(b["nyertes"]) < 0 and lepes < 5000:
			var v := Szabaly.varunk(b)
			if v.is_empty():
				break
			var lm := Szabaly.gep_lepes(b, v[0])
			var h := Szabaly.lep(b, v[0], lm)
			if h != "":
				_ellenoriz(false, "a gép szabálytalanul lépett: %s %s" % [h, lm])
				break
			_ellenoriz(Szabaly.agyu_db(b) < int(b["limit"]) or str(b["fazis"]) != "dont", "nem maradhat döntés süllyedés után")
			_ellenoriz(b["pohar"].size() + b["kez"].size() + b["kincs"].size() + b["agyu"].size() <= 13, "legfeljebb 13 kocka")
			lepes += 1
		_ellenoriz(int(b["nyertes"]) >= 0, "a meccs véget ér (%d)" % m)
		if int(b["nyertes"]) >= 0:
			_ellenoriz(int(b["jatekosok"][int(b["nyertes"])]["pont"]) >= Szabaly.CEL, "a győztesnek legalább 13 kincse van")
			for j in b["jatekosok"]:
				kap_db[int(j["kapitany"])] += 1
			kap_nyer[int(b["jatekosok"][int(b["nyertes"])]["kapitany"])] += 1
		for e in b["naplo"]:
			dontetlen += 1 if str(e["t"]) == "holtverseny" else 0
	print("kapitányok győzelmi aránya (meccsenként): ", range(6).map(func(k): return "%d%%" % int(100.0 * kap_nyer[k] / maxf(kap_db[k], 1))))
	print("holtversenyek: ", dontetlen)
	# képességek egyenként
	var c := _uj(2, 5)
	var i := int(c["soron"])
	c["jatekosok"][i]["kapitany"] = Szabaly.ROZI
	_ellenoriz(Szabaly.lehet_kepesseg(c, i), "Rozi a kör elején")
	Szabaly.lep(c, i, {"t": "kepesseg"})
	_ellenoriz(int(c["limit"]) == 4 and c["jatekosok"][i]["hasznalt"], "Rozi: 4 találat kell")
	_ellenoriz(not Szabaly.lehet_kepesseg(c, i), "csak egyszer")
	# JSON-oda-vissza
	var d: Dictionary = Szabaly.normalizal(JSON.parse_string(JSON.stringify(c)))
	_ellenoriz(Szabaly.varunk(d) == Szabaly.varunk(c) and int(d["limit"]) == 4, "JSON után ugyanaz")
	Szabaly.lep(c, i, {"t": "dob"})
	Szabaly.lep(d, i, {"t": "dob"})
	_ellenoriz(JSON.stringify(c["utolso"]) == JSON.stringify(d["utolso"]), "a véletlen is ugyanaz JSON után")
	# szövegek
	for ny in Nyelv.NYELVEK:
		for k in Nyelv.SZ["hu"]:
			_ellenoriz(Nyelv.SZ[ny].has(k), "hiányzó szöveg: %s/%s" % [ny, k])
	# a felület szkriptjei betöltődnek
	for sc in ["res://scripts/main.gd", "res://scripts/hajo.gd", "res://scripts/tal.gd", "res://scripts/rajz.gd",
			"res://scripts/halo.gd", "res://scripts/oktato.gd"]:
		_ellenoriz(load(sc) != null, "betöltés: " + sc)
	print("teszt kész, hibák: ", hibak)
	quit(1 if hibak > 0 else 0)
