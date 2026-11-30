extends Node
## Beállítások, statisztika és mentés (user://).

var mappa := "user://"
var beall := {"nev": "", "nyelv": "", "zene": 0.45, "hang": 0.8, "teljes": false,
	"azon": "", "tempo": 1.0, "segit": true}
var stat := {}
## a meccseken elnyert hajók: kapitány sorszáma (szövegként) -> hányszor nyerted el
var flotta := {}
const STAT_ALAP := {"jatszott": 0, "nyert": 0, "kincs": 0, "legjobb": 0, "sullyed": 0, "kepesseg": 0, "ido": 0.0}


func _ready() -> void:
	betolt()


func betolt() -> void:
	var b := _olvas("beallitas.json")
	for k in beall:
		if b.has(k) and (typeof(b[k]) == typeof(beall[k]) or (typeof(beall[k]) != TYPE_STRING and typeof(b[k]) == TYPE_FLOAT)):
			beall[k] = type_convert(b[k], typeof(beall[k]))
	if beall["nyelv"] == "":
		var n := OS.get_locale_language()
		beall["nyelv"] = n if n in Nyelv.NYELVEK else "en"
	if beall["azon"] == "":
		beall["azon"] = "%08x%08x" % [randi(), randi()]
		ment_beall()
	Nyelv.aktualis = beall["nyelv"]
	flotta = _olvas("flotta.json")
	stat = STAT_ALAP.duplicate()
	var s := _olvas("statisztika.json")
	for k in stat:
		if s.has(k):
			stat[k] = float(s[k])


## a játékos neve: amit beírt (átírható a Beállításokban és az Új játék menüben); ha nem írt semmit,
## a fiókja neve (a launcher vagy a honlap belépése adja); végső esetben „Játékos”
func nev() -> String:
	var n: String = str(beall["nev"]).strip_edges()
	if n != "":
		return n
	if Fiok.nev.strip_edges() != "":
		return Fiok.nev.strip_edges().left(16)
	return Nyelv.t("jatekos")


func _olvas(f: String) -> Dictionary:
	var p := mappa + f
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


func _ir(f: String, d: Dictionary) -> void:
	var fa := FileAccess.open(mappa + f, FileAccess.WRITE)
	if fa:
		fa.store_string(JSON.stringify(d))


func ment_beall() -> void:
	_ir("beallitas.json", beall)


## a meccs végén, az „én” szemszögéből
func meccs_vege(a: Dictionary, en: int) -> void:
	if en < 0 or en >= a["jatekosok"].size():
		return
	stat["jatszott"] += 1
	stat["nyert"] += 1 if int(a["nyertes"]) == en else 0
	stat["kincs"] += int(a["jatekosok"][en]["pont"])
	stat["ido"] += float(a.get("ido", 0.0))
	for e in a["naplo"]:
		if int(e.get("ki", -1)) != en:
			continue
		match str(e.get("t", "")):
			"haza":
				stat["legjobb"] = maxf(stat["legjobb"], int(e["db"]))
			"sullyed":
				stat["sullyed"] += 1
			"kepesseg":
				stat["kepesseg"] += 1
	_ir("statisztika.json", stat)

## egy elnyert hajó a gyűjteménybe; visszaadja, hányszor van már meg
func zsakmany(kapitany: int) -> int:
	var k := str(kapitany)
	flotta[k] = int(flotta.get(k, 0)) + 1
	_ir("flotta.json", flotta)
	return int(flotta[k])


func hajo_db(kapitany: int) -> int:
	return int(flotta.get(str(kapitany), 0))


func stat_torol() -> void:
	stat = STAT_ALAP.duplicate()
	_ir("statisztika.json", stat)


func ment_jatek(mentes: Dictionary) -> void:
	_ir("mentes.json", mentes)


func mentett_jatek() -> Dictionary:
	var d := _olvas("mentes.json")
	if not d.has("a") or int(d["a"].get("nyertes", 0)) >= 0:
		return {}
	return d


func torol_mentes() -> void:
	if FileAccess.file_exists(mappa + "mentes.json"):
		DirAccess.remove_absolute(mappa + "mentes.json")
