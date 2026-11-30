class_name Erfahrung
extends RefCounted
## Level-Kurve und alles, was Erfahrung vergibt.

## Erfahrung fuer den Schritt von Level 1 auf 2; jeder weitere Schritt kostet ZUWACHS mehr.
const ERSTER_SCHRITT := 40
const ZUWACHS := 12
const MAX_LEVEL := 200

## Gesamterfahrung, die man fuer dieses Level braucht.
static func fuer_level(level: int) -> int:
	var n := maxi(level - 1, 0)
	return ERSTER_SCHRITT * n + ZUWACHS * n * (n - 1) / 2

static func level(xp: int) -> int:
	var l := 1
	while l < MAX_LEVEL and xp >= fuer_level(l + 1):
		l += 1
	return l

## Einmalige Erfahrung je Charakter, wenn etwas zum ersten Mal gelingt.
## "rezept" und "gebaeude" sind fuer Abschnitt 3 vorgesehen, "quest" und "artefakt" fuer Abschnitt 4.
const ERSTES_MAL := {"ort": 8, "gegner": 10, "dok": 6, "sektion": 20, "tiefe": 10, "rezept": 15, "gebaeude": 25}
const ERSTES_MAL_TEXT := {"ort": "Neuer Ort entdeckt", "gegner": "Erster Sieg gegen diesen Gegner", "dok": "Neues Dokument gefunden",
	"sektion": "Neue Sektion betreten", "tiefe": "Neue Tiefen-Marke erreicht", "rezept": "Zum ersten Mal hergestellt", "gebaeude": "Neues Gebäude"}
const TIEFEN_MARKE := 10
const HEIMKEHR_PRO_TIEFE := 0.5

## Vergibt die Erfahrung fuer ein erstes Mal und merkt es sich. 0, wenn es nicht das erste Mal war.
static func erstes_mal(r: Raid, c: Charakter, art: String, id: String) -> int:
	var schluessel := "%s:%s" % [art, id]
	if c.entdeckt.has(schluessel) or not ERSTES_MAL.has(art):
		return 0
	c.entdeckt[schluessel] = true
	var vorher := r.xp
	r.xp_plus(int(ERSTES_MAL[art]), c)
	r.schreibe("%s. (+%d Erfahrung)" % [ERSTES_MAL_TEXT[art], r.xp - vorher])
	return r.xp - vorher

## Erfahrung fuers lebend Zurueckkommen, nach der groessten erreichten Tiefe. Schreibt sie dem Raid gut.
static func heimkehr_bonus(r: Raid, c: Charakter) -> int:
	var vorher := r.xp
	r.xp_plus(int(floor(r.max_tiefe * HEIMKEHR_PRO_TIEFE)), c)
	return r.xp - vorher
