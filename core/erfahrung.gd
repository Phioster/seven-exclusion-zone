class_name Erfahrung
extends RefCounted
## Level-Kurve und alles, was Erfahrung vergibt.

## Erfahrung fuer den Schritt von Level 1 auf 2; jeder weitere Schritt kostet ZUWACHS mehr.
const ERSTER_SCHRITT := 30
const ZUWACHS := 10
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
