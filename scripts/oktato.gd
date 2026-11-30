extends CanvasLayer
## Oktatóvideó-mód:  godot --path . --write-movie oktato.avi --fixed-fps 30 --resolution 1280x720 -- --oktato=hu
## A gép végigjátszik egy játszmát (a „te” helyeden is), és a fontos pillanatokban megáll,
## hogy felirattal elmagyarázza a szabályt. Beszéd nincs, csak a játék zenéje és hangjai.

const SZOVEG := {
	"hu": {
		"te": "Te",
		"intro": "Rumos Kocka – kalózos kockajáték 2–6 játékosnak",
		"cel": "Gyűjts kincset! Aki elsőként eléri a 13 kincset, kiváltja az utolsó kört – a végén a legtöbb kincs nyer.",
		"kockak": "A pohárban 13 kocka van: zöld kereskedőhajók (sok kincs), sárga fregattok és piros hadihajók (sok ágyúgolyó).",
		"kapitany": "Mindenkinek van egy kapitánya. A képessége egyszer használható a játékban – lent látod a leírását.",
		"dobas": "Mindig 3 kockával dobsz. A kincs és az ágyúgolyó félrekerül, a hullámos kockát a következő dobásnál újra dobod.",
		"dont": "Minden dobás után te döntesz: dobsz tovább, vagy hazaviszed a kör kincsét.",
		"haza": "A hazavitt kincs már biztos: felkerül a kártyádra, és a következő kalóz jön.",
		"sullyed": "Ha a körben 3 ágyúgolyó gyűlik össze, a hajó elsüllyed – a kör kincse elvész!",
		"kepesseg": "Kapitányi képesség! Mindegyik csak egyszer használható, ezért érdemes jókor bevetni.",
		"utantolt": "Ha kifogy a pohár, a kör kincses kockái visszakerülnek bele – a kincs megmarad.",
		"tovabb": "És így tovább, amíg valaki el nem éri a 13 kincset…",
		"utolso_kor": "13 kincs! Most mindenki sorra kerül még egyszer, hogy utolérje – utána a legtöbb kincs nyer.",
		"agyu": "Ágyúgolyó! Minden ágyúgolyós kocka egy találat – három találattól elsüllyed a hajó.",
		"zsakmany": "A győztes elnyeri a második helyezett kapitányának hajóját – a „Flottám” menüben gyűjtheted őket.",
		"outro": "Játssz gép ellen, egy gépen többen vagy online – a böngészőben, telefonon vagy a ParthLauncherrel!",
	},
	"en": {
		"te": "You",
		"intro": "Rumos Kocka – a pirate dice game for 2–6 players",
		"cel": "Collect treasure! The first to reach 13 triggers the last round – in the end, the most treasure wins.",
		"kockak": "The cup holds 13 dice: green merchant ships (lots of treasure), yellow frigates and red warships (lots of cannonballs).",
		"kapitany": "Everyone has a captain. Each ability can be used once per game – its description is shown below.",
		"dobas": "You always roll 3 dice. Treasure and cannonballs are set aside; wave dice are rolled again next time.",
		"dont": "After every roll you decide: roll again, or bank this turn’s treasure.",
		"haza": "Banked treasure is safe: it goes onto your card, and the next pirate plays.",
		"sullyed": "If 3 cannonballs gather in one turn, the ship sinks – the turn’s treasure is lost!",
		"kepesseg": "Captain’s ability! Each can be used only once, so pick the right moment.",
		"utantolt": "If the cup runs out, the turn’s treasure dice go back in – the treasure is kept.",
		"tovabb": "And so on, until someone reaches 13 treasure…",
		"utolso_kor": "13 treasure! Now everyone gets one more turn to catch up – then the most treasure wins.",
		"agyu": "Cannonball! Every cannonball die is a hit – three hits sink the ship.",
		"zsakmany": "The winner captures the ship of the runner-up’s captain – collect them in the “My fleet” menu.",
		"outro": "Play against the computer, with friends on one device or online – in the browser, on your phone or with ParthLauncher!",
	},
	"de": {
		"te": "Du",
		"intro": "Rumos Kocka – ein Piraten-Würfelspiel für 2–6 Spieler",
		"cel": "Sammle Schätze! Wer zuerst 13 erreicht, löst die letzte Runde aus – am Ende gewinnt, wer die meisten hat.",
		"kockak": "Im Becher sind 13 Würfel: grüne Handelsschiffe (viel Schatz), gelbe Fregatten und rote Kriegsschiffe (viele Kanonenkugeln).",
		"kapitany": "Jeder hat einen Kapitän. Seine Fähigkeit ist pro Spiel einmal nutzbar – die Beschreibung steht unten.",
		"dobas": "Du würfelst immer mit 3 Würfeln. Schätze und Kanonenkugeln kommen beiseite, Wellenwürfel würfelst du beim nächsten Mal erneut.",
		"dont": "Nach jedem Wurf entscheidest du: weiterwürfeln oder den Schatz des Zuges sichern.",
		"haza": "Gesicherter Schatz ist sicher: er kommt auf deine Karte, und der nächste Pirat ist dran.",
		"sullyed": "Sammeln sich in einem Zug 3 Kanonenkugeln, sinkt das Schiff – der Schatz des Zuges ist verloren!",
		"kepesseg": "Kapitänsfähigkeit! Jede ist nur einmal nutzbar – wähle den richtigen Moment.",
		"utantolt": "Ist der Becher leer, kommen die Schatzwürfel des Zuges zurück hinein – der Schatz bleibt.",
		"tovabb": "Und so weiter, bis jemand 13 Schätze hat…",
		"utolso_kor": "13 Schätze! Jetzt sind alle noch einmal dran, um aufzuholen – dann gewinnt, wer die meisten hat.",
		"agyu": "Kanonenkugel! Jeder Kanonenkugel-Würfel ist ein Treffer – drei Treffer versenken das Schiff.",
		"zsakmany": "Der Sieger kapert das Schiff des Kapitäns auf Platz zwei – sammle sie im Menü „Meine Flotte“.",
		"outro": "Spiel gegen den Computer, zu mehreren an einem Gerät oder online – im Browser, auf dem Handy oder mit dem ParthLauncher!",
	},
}

var m: Node                 # a főjelenet (main.gd)
var nyelv := "hu"
var _volt := {}             # mely magyarázat hangzott már el
var _panel: PanelContainer
var _cimke: Label
var _foglalt := false
var _korok := 0
var _dobasok := 0


func _init(fo: Node, ny: String) -> void:
	m = fo
	nyelv = ny if SZOVEG.has(ny) else "hu"
	layer = 100


func t(k: String) -> String:
	return str(SZOVEG[nyelv][k])


func _ready() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.035, 0.025, 0.9)
	sb.border_color = Rajz.ARANY_SOT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	# a felirat a jobb alsó lépéspanel helyén jelenik meg (oktató módban az üres), így semmit nem takar
	_panel.position = Vector2(536, 538)
	_panel.size = Vector2(724, 100)
	_panel.custom_minimum_size = Vector2(724, 0)
	_panel.modulate.a = 0.0
	add_child(_panel)
	_cimke = Label.new()
	_cimke.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cimke.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cimke.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cimke.add_theme_font_override("font", Rajz.szoveg_betu)
	_cimke.add_theme_font_size_override("font_size", 23)
	_cimke.add_theme_color_override("font_color", Color("f3e6c4"))
	_panel.add_child(_cimke)


## felirat megjelenítése: beúszik, kitart (a hosszához igazítva), kiúszik
func felirat(k: String, ido := 0.0) -> void:
	while _foglalt:               # egyszerre csak egy felirat
		await get_tree().process_frame
	_foglalt = true
	await _mutat(k, ido)
	_foglalt = false


func _mutat(k: String, ido: float) -> void:
	var s := t(k)
	_cimke.text = s
	# a menünél (még nincs asztal) a menüpanel alatt, teljes szélességben; az asztalnál a lépéspanel helyén
	var asztal: bool = m.get("_tal") != null
	_panel.custom_minimum_size = Vector2(724 if asztal else 1060, 0)
	_panel.size = Vector2(724 if asztal else 1060, 0)
	_panel.position.x = 536 if asztal else 110
	await get_tree().process_frame
	_panel.position.y = (622 - _panel.size.y / 2.0) if asztal else (676 - _panel.size.y / 2.0)
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.35)
	await tw.finished
	await get_tree().create_timer(ido if ido > 0.0 else clampf(1.6 + s.length() * 0.055, 3.2, 8.5)).timeout
	tw = create_tween()
	tw.tween_property(_panel, "modulate:a", 0.0, 0.35)
	await tw.finished


func _egyszer(k: String) -> void:
	if _volt.has(k):
		return
	_volt[k] = true
	await felirat(k)


## a főjelenet hívja minden esemény animálása előtt; az első előfordulásnál megáll és magyaráz
func esemeny_elott(e: Dictionary) -> void:
	match str(e.get("t", "")):
		"kor":
			_korok += 1
			if _korok == 7:
				Adat.beall["tempo"] = 2.6
				felirat("tovabb")
		"dobas":
			_dobasok += 1
			var agyus := false
			for d in e.get("dobas", []):
				agyus = agyus or int(d[1]) == Szabaly.AGYU
			if agyus and _dobasok > 1:
				await _egyszer("agyu")
			if _dobasok == 1:
				await _egyszer("dobas")
			elif _dobasok == 2:
				await _egyszer("dont")
		"haza", "sullyed", "kepesseg", "utantolt", "utolso_kor":
			if str(e["t"]) == "utolso_kor":
				Adat.beall["tempo"] = 1.6
			await _egyszer(str(e["t"]))


## a játszma vége után
func vege() -> void:
	await get_tree().create_timer(3.0).timeout
	await felirat("zsakmany")
	await felirat("outro")
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func indit() -> void:
	await get_tree().create_timer(0.8).timeout
	await felirat("intro", 3.8)
	m.indit_oktato(t("te"))
	m.jatek_fut = false          # amíg a bevezető szól, áll a játék
	await get_tree().create_timer(1.5).timeout
	await felirat("cel")
	await felirat("kockak")
	await felirat("kapitany")
	m.jatek_fut = true
