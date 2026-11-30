class_name TestCase
extends RefCounted
## Basis fuer alle Testsuiten. Jede Methode, die mit test_ beginnt, ist ein Test.

var tree: SceneTree
var fails: Array[String] = []
var current := ""
var _spawned: Array[Node] = []

func _fail(msg: String) -> void:
	fails.append("%s: %s" % [current, msg])

func assert_true(c: bool, msg := "") -> void:
	if not c:
		_fail("erwartet wahr. " + msg)

func assert_false(c: bool, msg := "") -> void:
	if c:
		_fail("erwartet falsch. " + msg)

func assert_eq(a: Variant, b: Variant, msg := "") -> void:
	if typeof(a) != typeof(b) and not (a is float and b is int) and not (a is int and b is float) \
			and not ((a is String or a is StringName) and (b is String or b is StringName)):
		_fail("Typen verschieden: %s (%s) != %s (%s). %s" % [a, type_string(typeof(a)), b, type_string(typeof(b)), msg])
	elif a != b:
		_fail("%s != %s. %s" % [a, b, msg])

func assert_almost_eq(a: float, b: float, eps := 0.001, msg := "") -> void:
	if absf(a - b) > eps:
		_fail("%s !~ %s. %s" % [a, b, msg])

func assert_between(v: float, lo: float, hi: float, msg := "") -> void:
	if v < lo or v > hi:
		_fail("%s nicht in [%s, %s]. %s" % [v, lo, hi, msg])

## Haengt einen Knoten an die Wurzel; wird nach dem Test entfernt.
func spawn(n: Node) -> Node:
	tree.root.add_child(n)
	_spawned.append(n)
	return n

func frames(n: int) -> void:
	for i in n:
		await tree.process_frame

func cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	await tree.process_frame

## Prueft, dass alle sichtbaren Knoepfe im Bild liegen und grosse Knoepfe gross genug sind.
## Gibt "" zurueck, wenn alles passt, sonst die Beschreibung des ersten Fehlers.
func pruefe_layout(wurzel: Control, groesse: Vector2) -> String:
	var bild := Rect2(wurzel.global_position, groesse).grow(1.0)
	var stapel: Array[Node] = [wurzel]
	var anzahl := 0
	while not stapel.is_empty():
		var n: Node = stapel.pop_back()
		for k in n.get_children():
			stapel.append(k)
		if not (n is Button) or not (n as Button).is_visible_in_tree():
			continue
		var b := n as Button
		var im_rollbereich := false
		var p := b.get_parent()
		while p != null and p != wurzel:
			if p is ScrollContainer:
				im_rollbereich = true
			p = p.get_parent()
		anzahl += 1
		var r := b.get_global_rect()
		if not im_rollbereich and not bild.encloses(r):
			return "%s liegt ausserhalb: %s" % [b.name, r]
		if b.is_in_group("gross") and r.size.y < 95.0:
			return "%s ist zu niedrig: %s" % [b.name, r.size.y]
		if r.size.x < 60.0:
			return "%s ist zu schmal: %s" % [b.name, r.size.x]
	return "" if anzahl > 0 else "keine Knoepfe gefunden"

func db() -> Node:
	return tree.root.get_node("Database")
