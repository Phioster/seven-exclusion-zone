class_name Inventar
extends RefCounted
## Rucksack mit Plaetzen und Gewicht, plus angelegte Ausruestung.

const BASIS_PLAETZE := 8
const BASIS_TRAGKRAFT := 20.0
const LANGSAM_AB := 1.0
const STOPP_AB := 1.5
const AUSRUESTUNG := ["waffe", "nahkampf", "helm", "weste", "rucksack"]

var stapel: Array[ItemStack] = []
var waffe: ItemStack
var nahkampf: ItemStack
var helm: ItemStack
var weste: ItemStack
var rucksack: ItemStack
var bonus_tragkraft := 0.0
var gewicht_faktor := 1.0   ## Perk "Platzsparend"; setzt Charakter.aktualisiere_boni()

func plaetze() -> int:
	return BASIS_PLAETZE + (int(rucksack.data().get("plaetze", 0)) if rucksack != null else 0)

func tragkraft() -> float:
	var t := BASIS_TRAGKRAFT + bonus_tragkraft
	if rucksack != null:
		t += float(rucksack.data().get("tragkraft", 0.0))
	return maxf(t, 1.0)

func ausruestung() -> Array[ItemStack]:
	var out: Array[ItemStack] = []
	for platz in AUSRUESTUNG:
		var s: ItemStack = get(platz)
		if s != null:
			out.append(s)
	return out

func gewicht() -> float:
	var g := 0.0
	for s in stapel:
		g += s.gewicht()
	for s in ausruestung():
		g += s.gewicht()
	return g * gewicht_faktor

func last() -> float:
	return gewicht() / tragkraft()

func ist_langsam() -> bool:
	return last() > LANGSAM_AB + 0.0001

func kann_gehen() -> bool:
	return last() < STOPP_AB - 0.0001

func frei() -> int:
	return plaetze() - stapel.size()

## nur_herkunft: "" zaehlt alles, sonst nur Stapel mit dieser Herkunft (z. B. "fund").
func count_of(id: String, nur_herkunft := "") -> int:
	var c := 0
	for s in stapel:
		if s.id == id and (nur_herkunft == "" or s.herkunft == nur_herkunft):
			c += s.n
	return c

## Gibt zurueck, wie viele NICHT passten.
func add(id: String, n: int, gebracht := false, zustand := 100.0, herkunft := "") -> int:
	var d := Daten.item(id)
	if d.is_empty():
		return n
	var smax := int(d.get("stapel", 1))
	var rest := n
	if smax > 1:
		for s in stapel:
			if rest <= 0:
				break
			if s.id == id and s.herkunft == herkunft and s.n < smax:
				var k := mini(rest, smax - s.n)
				s.n += k
				if gebracht:
					s.mit += k
				rest -= k
	while rest > 0 and frei() > 0:
		var k := mini(rest, smax)
		var neu := ItemStack.make(id, k, gebracht, zustand)
		neu.herkunft = herkunft
		stapel.append(neu)
		rest -= k
	return rest

## Nimmt einen fertigen Stapel als Ganzes auf (Waffen mit Magazin usw.). false, wenn kein Platz.
func add_stack(s: ItemStack) -> bool:
	var smax := int(s.data().get("stapel", 1))
	if smax > 1:
		var probe := kopie_ohne_wirkung()
		if probe.nimm_von(s.kopie()) < s.n:
			return false
		nimm_von(s.kopie())
		return true
	if frei() <= 0:
		return false
	stapel.append(s)
	return true

## Nimmt von einem stapelbaren Stapel so viel auf, wie passt, und zieht es dort ab.
## Der mitgebrachte Anteil wandert mit. Gibt die aufgenommene Menge zurueck.
func nimm_von(s: ItemStack) -> int:
	var mit_vorher := s.mit
	var fund := s.n - mit_vorher
	var mit_genommen := mit_vorher - add(s.id, mit_vorher, true, s.zustand, s.herkunft)
	var fund_genommen := fund - add(s.id, fund, false, s.zustand, s.herkunft)
	s.mit = mit_vorher - mit_genommen
	s.n = (mit_vorher - mit_genommen) + (fund - fund_genommen)
	return mit_genommen + fund_genommen

## Legt angebrochene Stapel desselben Gegenstands zusammen (alte Spielstaende hatten sie getrennt).
func verdichte() -> void:
	var i := 0
	while i < stapel.size():
		var a := stapel[i]
		var smax := int(a.data().get("stapel", 1))
		if smax > 1:
			var j := i + 1
			while j < stapel.size() and a.n < smax:
				var b := stapel[j]
				if b.id == a.id and b.herkunft == a.herkunft:
					var k := mini(smax - a.n, b.n)
					var mit_k := mini(maxi(b.mit - (b.n - k), 0), k)   # Gefundenes wandert zuerst
					b.n -= k
					a.n += k
					a.mit += mit_k
					if b.n <= 0:
						stapel.remove_at(j)
						continue
				j += 1
		i += 1

func kopie_ohne_wirkung() -> Inventar:
	return Inventar.from_dict(to_dict())

## x = Gefundenes entfernt, y = Mitgebrachtes entfernt. Gefundenes zuerst.
func remove(id: String, n: int) -> Vector2i:
	var out := Vector2i.ZERO
	var rest := n
	# Unmarkiertes geht vor Raidfunden weg, damit die fuer Auftraege bleiben.
	for durchgang in [[false, false], [true, false], [false, true], [true, true]]:
		var gebracht: bool = durchgang[0]
		for i in range(stapel.size() - 1, -1, -1):
			if rest <= 0:
				break
			var s := stapel[i]
			if s.id != id or (s.herkunft != "") != durchgang[1]:
				continue
			var k := mini(rest, s.mit if gebracht else s.n - s.mit)
			if k <= 0:
				continue
			if gebracht:
				s.mit -= k
				out.y += k
			else:
				out.x += k
			s.n -= k
			rest -= k
			if s.n <= 0:
				stapel.remove_at(i)
	return out

static func platz_fuer(d: Dictionary) -> String:
	match str(d.get("kat", "")):
		"waffe":
			return "nahkampf" if d.get("art", "") == "nahkampf" else "waffe"
		"ruestung":
			return str(d.get("platz", ""))
		"rucksack":
			return "rucksack"
	return ""

## Legt den Stapel an und tauscht mit dem bisher Angelegten.
func anlegen(index: int) -> bool:
	if index < 0 or index >= stapel.size():
		return false
	var s := stapel[index]
	var platz := platz_fuer(s.data())
	if platz == "":
		return false
	var alt: ItemStack = get(platz)
	if platz == "rucksack":
		var neu_plaetze := BASIS_PLAETZE + int(s.data().get("plaetze", 0))
		var danach := stapel.size() - (0 if alt != null else 1)
		if danach > neu_plaetze:
			return false
	set(platz, s)
	if alt != null:
		stapel[index] = alt
	else:
		stapel.remove_at(index)
	return true

## Nimmt Ausruestung ab und legt sie in den Rucksack.
func ablegen(platz: String) -> bool:
	if not AUSRUESTUNG.has(platz):
		return false
	var s: ItemStack = get(platz)
	if s == null:
		return false
	var plaetze_danach := plaetze()
	if platz == "rucksack":
		plaetze_danach = BASIS_PLAETZE
	if stapel.size() + 1 > plaetze_danach:
		return false
	set(platz, null)
	stapel.append(s)
	return true

func to_dict() -> Dictionary:
	var d := {"stapel": [], "bonus": bonus_tragkraft}
	for s in stapel:
		d.stapel.append(s.to_dict())
	for platz in AUSRUESTUNG:
		var s: ItemStack = get(platz)
		d[platz] = s.to_dict() if s != null else null
	return d

static func from_dict(d: Dictionary) -> Inventar:
	var inv := Inventar.new()
	inv.bonus_tragkraft = float(d.get("bonus", 0.0))
	for sd in d.get("stapel", []):
		inv.stapel.append(ItemStack.from_dict(sd))
	for platz in AUSRUESTUNG:
		var sd: Variant = d.get(platz)
		if sd is Dictionary:
			inv.set(platz, ItemStack.from_dict(sd))
	return inv
