class_name Daten
extends RefCounted
## Zugriff auf die Datenbank aus reinen Regelklassen.

static func db() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Database")

static func item(id: String) -> Dictionary:
	return db().item(id)

static func gegner(id: String) -> Dictionary:
	return db().gegner(id)

static func tabelle(name: String) -> Variant:
	return db().tabelle(name)

static func sektion(nr: int) -> Dictionary:
	return db().sektion(nr)
