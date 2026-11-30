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

func db() -> Node:
	return tree.root.get_node("Database")
