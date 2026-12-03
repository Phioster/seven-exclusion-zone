class_name Werte
extends RefCounted
## Ueberlebenswerte und Zustaende einer Figur. Alle Werte 0..100.

const HUNGER_PRO_SCHRITT := 0.7
const DURST_PRO_SCHRITT := 1.0
const ENERGIE_PRO_SCHRITT := 0.8
const WAERME_SCHRITT := 3.0
const HEILUNG := 0.5
const MANGEL_SCHADEN := 1.0
const BLUTUNG_LEICHT := 1.0
const BLUTUNG_SCHWER := 3.0
const KRANK_SCHADEN := 0.3
const GIFT_SCHADEN := 1.5
const GIFT_DAUER := 20
const STRAHLENKRANK_AB := 60.0
const STRAHLENKRANK_SCHADEN := 0.5
const KAELTE_SCHADEN := 0.5
const KAELTE_KRANK_CHANCE := 0.10
const STRAHLUNG_MAX_ABZUG := 0.3
const ERHOLT_AB := 20.0
const KAMPF_BLUTUNG_LEICHT := 1.0
const KAMPF_BLUTUNG_SCHWER := 2.0
const KAMPF_ENERGIE := 1.5
const ZUSTAENDE := ["blutung_leicht", "blutung_schwer", "krank", "vergiftet", "strahlenkrank", "erschoepft"]

var leben := 100.0
var energie := 100.0
var hunger := 100.0
var durst := 100.0
var waerme := 70.0
var strahlung := 0.0
var bonus_leben := 0.0
var zustaende := {}   ## Name -> verbleibende Schritte, -1 = bis geheilt
## Faktoren aus Perks und Paket (nur Abweichungen von 1,0). Setzt Charakter.aktualisiere_boni().
## Sie stehen hier und nicht im Schritt-Kontext, damit auch jede Probe-Kopie mit ihnen rechnet.
var f := {}
const FAKTOR_NAMEN := ["hunger_durst", "energie_schritt", "energie_kampf", "zustand_schaden", "mangel_schaden", "krankheit", "strahlung"]

func fk(name: String) -> float:
	return float(f.get(name, 1.0))

func max_leben() -> float:
	return maxf(100.0 - strahlung * STRAHLUNG_MAX_ABZUG + bonus_leben, 1.0)

func hat(z: String) -> bool:
	return zustaende.has(z)

func setze(z: String) -> void:
	zustaende[z] = GIFT_DAUER if z == "vergiftet" else -1

func heile(z: String) -> bool:
	return zustaende.erase(z)

func tot() -> bool:
	return leben <= 0.0

func blutet() -> bool:
	return hat("blutung_leicht") or hat("blutung_schwer")

## Abgeleitete Zustaende nachziehen und Werte begrenzen.
func aktualisiere(in_basis := false) -> void:
	# Auf Tausendstel runden: so ist der gespeicherte Stand exakt der gespielte.
	hunger = snappedf(clampf(hunger, 0.0, 100.0), 0.001)
	durst = snappedf(clampf(durst, 0.0, 100.0), 0.001)
	energie = snappedf(clampf(energie, 0.0, 100.0), 0.001)
	waerme = snappedf(clampf(waerme, 0.0, 100.0), 0.001)
	strahlung = snappedf(clampf(strahlung, 0.0, 100.0), 0.001)
	leben = snappedf(clampf(leben, 0.0, max_leben()), 0.001)
	if strahlung >= STRAHLENKRANK_AB and not in_basis:
		zustaende["strahlenkrank"] = -1
	elif strahlung < STRAHLENKRANK_AB:
		zustaende.erase("strahlenkrank")
	if energie <= 0.0:
		zustaende["erschoepft"] = -1
	elif energie >= ERHOLT_AB:
		zustaende.erase("erschoepft")

## Ein Schritt von 10 Minuten. ctx: ueberladen, ziel_waerme, in_basis.
func schritt(ctx: Dictionary, rng: Rng = null) -> Array[String]:
	var meldungen: Array[String] = []
	var in_basis := bool(ctx.get("in_basis", false))
	if not in_basis:
		hunger -= HUNGER_PRO_SCHRITT * fk("hunger_durst")
		durst -= DURST_PRO_SCHRITT * fk("hunger_durst")
		energie -= ENERGIE_PRO_SCHRITT * fk("energie_schritt") * (2.0 if ctx.get("ueberladen", false) else 1.0)
	var ziel := float(ctx.get("ziel_waerme", 70.0))
	waerme = move_toward(waerme, ziel, WAERME_SCHRITT)
	aktualisiere(in_basis)

	var schaden_summe := 0.0
	if hunger <= 0.0:
		schaden_summe += MANGEL_SCHADEN * fk("mangel_schaden")
	if durst <= 0.0:
		schaden_summe += MANGEL_SCHADEN * fk("mangel_schaden")
	if hat("blutung_leicht"):
		schaden_summe += BLUTUNG_LEICHT * fk("zustand_schaden")
	if hat("blutung_schwer"):
		schaden_summe += BLUTUNG_SCHWER * fk("zustand_schaden")
	if hat("krank"):
		schaden_summe += KRANK_SCHADEN * fk("zustand_schaden")
	if hat("vergiftet"):
		schaden_summe += GIFT_SCHADEN * fk("zustand_schaden")
		zustaende["vergiftet"] = int(zustaende["vergiftet"]) - 1
		if int(zustaende["vergiftet"]) <= 0:
			zustaende.erase("vergiftet")
			meldungen.append("Das Gift lässt nach.")
	if hat("strahlenkrank") and not in_basis:
		schaden_summe += STRAHLENKRANK_SCHADEN
	if waerme <= 0.0:
		schaden_summe += KAELTE_SCHADEN
		if rng != null and not hat("krank") and rng.chance(KAELTE_KRANK_CHANCE * fk("krankheit")):
			setze("krank")
			meldungen.append("Du hast dich erkältet und wirst krank.")

	if schaden_summe > 0.0:
		leben -= schaden_summe
	elif hunger > 50.0 and durst > 50.0 and waerme > 50.0:
		leben += HEILUNG
	aktualisiere(in_basis)
	return meldungen

func kampfrunde() -> void:
	leben -= kampf_blutung()
	energie -= KAMPF_ENERGIE * fk("energie_kampf")
	aktualisiere()

## Blutungsschaden der naechsten Kampfrunde.
func kampf_blutung() -> float:
	return ((KAMPF_BLUTUNG_LEICHT if hat("blutung_leicht") else 0.0) + (KAMPF_BLUTUNG_SCHWER if hat("blutung_schwer") else 0.0)) * fk("zustand_schaden")

## Ungewaehlter Schaden laesst mindestens 1 Leben. Gibt den echten Schaden zurueck.
func schaden(menge: float, gewaehlt: bool) -> float:
	var vorher := leben
	leben -= maxf(menge, 0.0)
	if not gewaehlt and leben < 1.0:
		leben = minf(vorher, 1.0)
	leben = snappedf(maxf(leben, 0.0), 0.001)
	return vorher - leben

func _wuerde_wirken(w: Dictionary) -> bool:
	if float(w.get("leben", 0.0)) > 0.0 and leben < max_leben():
		return true
	for k in ["hunger", "durst", "energie", "waerme"]:
		if float(w.get(k, 0.0)) > 0.0 and float(get(k)) < 100.0:
			return true
	if float(w.get("strahlung", 0.0)) < 0.0 and strahlung > 0.0:
		return true
	for z in w.get("heilt", []):
		if hat(str(z)):
			return true
	return _bremst(w)

## Ein einfacher Verband heilt keine starke Blutung, macht aber eine leichte daraus.
func _bremst(w: Dictionary) -> bool:
	var heilt: Array = w.get("heilt", [])
	return hat("blutung_schwer") and heilt.has("blutung_leicht") and not heilt.has("blutung_schwer")

## Starke Blutung wird zur leichten, sonst heilt die leichte. Fuer Verband und Schlaf.
func lindere_blutung() -> void:
	if hat("blutung_schwer"):
		heile("blutung_schwer")
		setze("blutung_leicht")
	else:
		heile("blutung_leicht")

## Wendet eine Item-Wirkung an. false, wenn sie nichts aendern wuerde.
func wirkung(w: Dictionary, faktor := 1.0, rng: Rng = null) -> bool:
	if not _wuerde_wirken(w):
		return false
	if _bremst(w):
		lindere_blutung()
	else:
		for z in w.get("heilt", []):
			heile(str(z))
	var dosis := float(w.get("strahlung", 0.0))
	strahlung += dosis * (fk("strahlung") if dosis > 0.0 else 1.0)
	strahlung = clampf(strahlung, 0.0, 100.0)
	leben = minf(leben + float(w.get("leben", 0.0)) * faktor, max_leben())
	for k in ["hunger", "durst", "energie", "waerme"]:
		set(k, float(get(k)) + float(w.get(k, 0.0)))
	if rng != null and float(w.get("risiko_krank", 0.0)) > 0.0 and rng.chance(float(w.risiko_krank) * fk("krankheit")):
		setze("krank")
	aktualisiere()
	return true

func naechster_schritt_toedlich(ctx: Dictionary) -> bool:
	var probe := Werte.from_dict(to_dict())
	probe.schritt(ctx)
	return probe.tot()

func to_dict() -> Dictionary:
	return {"leben": leben, "energie": energie, "hunger": hunger, "durst": durst, "waerme": waerme,
		"strahlung": strahlung, "bonus_leben": bonus_leben, "zustaende": zustaende.duplicate(), "f": f.duplicate()}

static func from_dict(d: Dictionary) -> Werte:
	var w := Werte.new()
	for k in ["leben", "energie", "hunger", "durst", "waerme", "strahlung", "bonus_leben"]:
		w.set(k, float(d.get(k, w.get(k))))
	var fd: Variant = d.get("f", {})
	if fd is Dictionary:
		for k in fd:
			if FAKTOR_NAMEN.has(str(k)):
				w.f[str(k)] = clampf(float(fd[k]), 0.1, 1.0)
	var z: Dictionary = d.get("zustaende", {})
	for k in z:
		if ZUSTAENDE.has(str(k)):
			w.zustaende[str(k)] = int(z[k])
	return w
