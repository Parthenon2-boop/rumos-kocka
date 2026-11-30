# Rumos Kocka

Kalózos „szerencsét próbálsz?” kockajáték 2–6 játékosnak (Godot 4.7.2). Magyar, angol, német.
Windows, macOS, Android és böngésző; gép ellen, egy gépen többen, vagy online szobakóddal.

Saját játék saját nevekkel, rajzokkal, hangokkal és zenével.

## Szabályok röviden

- A pohárban 13 kocka van: 6 zöld kereskedőhajó, 4 sárga fregatt, 3 piros hadihajó.
  A lapok: kincs (aranyérme), hullám (újradobható), ágyúgolyó (találat).
- A körödben mindig 3 kockával dobsz (a kézben maradt hullámos kockákat újra, a hiányzót a pohárból húzod).
  A kincs és az ágyúgolyó félrekerül. **3 ágyúgolyónál a hajó elsüllyed**, a kör kincse elvész.
- Minden dobás után: dobsz tovább, vagy hazaviszed a kincset.
- Aki elsőként eléri a **13 kincset**, kiváltja az utolsó kört; a legtöbb kincs nyer (holtversenynél még egy kör).
- **Kapitányok** (egyszer használható képesség): Félszemű Bors (mentőcsónak), Rumos Rozi (vastag deszka),
  Horgony Henrik (horgonyvetés), Ágyús Agáta (ágyútűz), Térképes Teodor (új útvonal), Papagájos Pál (papagájsúgás).

## Fejlesztés

| Mappa | Mi van benne |
|---|---|
| `scripts/szabaly.gd` | a teljes szabály és a gépi játékos (felület nélkül) |
| `scripts/main.gd` | menük, asztal, animációk, egy gépen több ember, online szoba |
| `scripts/tal.gd`, `hajo.gd`, `rajz.gd` | a középső asztal, a játékoskártyák, a kockák rajzolása |
| `scripts/halo.gd` | online: Supabase Realtime broadcast (`tv-rk-KÓD` csatorna), a lépések titkosítva |
| `scripts/oktato.gd` | oktatóvideó-mód (felirat, beszéd nélkül) |
| `tools/hangok.py` | a hangok és a zene, programból (saját) |
| `tools/racs_vago.py` | a ChatGPT-ből letöltött rácsos képek szétvágása az `art/` mappába |
| `tools/futtat.ps1` | Godot-parancs időkorláttal (ha beragadna, a saját folyamatát állítja le) |
| `tests/` | `teszt.gd` szabályteszt (400 gépi meccs), `jelzo.gd` helyi próbaszerver, `betuk.gd` betűellenőrzés |

```
godot --headless --path . -s res://tests/teszt.gd
godot --headless --path . -s res://tests/betuk.gd
godot --path . -- --kep=kep.png --asztal --sajat         # képernyőkép, amikor az ember dönt
godot --path . --write-movie oktato.avi --fixed-fps 30 --resolution 1280x720 -- --oktato=hu
godot --headless --path . --script res://tests/jelzo.gd   # + --proba-gazda=KOD / --proba-vendeg=KOD --jelzo=ws://127.0.0.1:27031/ws
```

Kiadás: `git tag vX.Y && git push origin vX.Y` – a GitHub Actions elkészíti a Windows, macOS, web
és (a tároló titkaival) Android csomagot.

Betűk: Cinzel és EB Garamond (SIL Open Font License, `fonts/OFL-*.txt`).
