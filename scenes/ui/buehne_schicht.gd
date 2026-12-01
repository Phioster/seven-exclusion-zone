class_name BuehneSchicht
extends Control
## Eine Wetter- oder Effektschicht ueber der Buehne. Zeichnet sich selbst in groben Pixeln.

const P := 4   ## Pixelgroesse der Buehne
const NEBEL_BREITE := 96.0 * P * 2   ## Breite einer Nebelbahn auf dem Bildschirm

var art := "regen"
var zeit := 0.0
var _takt := 0.0
var _saat := 1

static var _nebel_tex: Texture2D

func _init(schicht_art := "regen") -> void:
	art = schicht_art
	name = schicht_art
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true   # nichts ragt ueber das Bild hinaus (z. B. in den Streifen des Ortsschilds)
	set_process(false)

## Schaltet die Bewegung an oder aus; das Bild selbst bleibt sichtbar.
func bewege(an: bool) -> void:
	set_process(an and art != "kaelte")

func _process(delta: float) -> void:
	zeit += delta
	if art == "rauschen":
		_takt += delta
		if _takt < 0.09:
			return
		_takt = 0.0
		_saat += 1
	queue_redraw()

static func _zufall(n: int) -> float:
	return float(hash(n) % 10007) / 10007.0

## Linke Kante der ersten Nebelbahn. Gleitet stufenlos: am Raster einrasten sah wie Ruckeln aus.
static func nebel_x(t: float, lage: int) -> float:
	var tempo := 14.0 if lage == 0 else -9.0
	return fposmod(t * tempo + lage * 300.0, NEBEL_BREITE) - NEBEL_BREITE

static func nebel_textur() -> Texture2D:
	if _nebel_tex == null:
		var rausch := FastNoiseLite.new()
		rausch.seed = 7
		rausch.frequency = 0.035
		var bild := Image.create(96, 50, false, Image.FORMAT_RGBA8)
		for y in 50:
			for x in 96:
				# nahtlos in x: zwei Proben ueberblenden
				var a := rausch.get_noise_2d(x, y * 2.2)
				var b := rausch.get_noise_2d(x - 96, y * 2.2)
				var w := float(x) / 95.0
				var v := lerpf(a, b, w) * 0.5 + 0.5
				v *= clampf(float(y) / 22.0, 0.0, 1.0)   # oben duenner
				var alpha := 0.0
				if v > 0.62:
					alpha = 0.34
				elif v > 0.5:
					alpha = 0.2
				elif v > 0.4:
					alpha = 0.09
				bild.set_pixel(x, y, Color(0.68, 0.72, 0.68, alpha))
		_nebel_tex = ImageTexture.create_from_image(bild)
	return _nebel_tex

func _draw() -> void:
	var w := size.x
	var h := size.y
	match art:
		"regen":
			for i in 80:
				var x := fposmod(_zufall(i) * w - zeit * 60.0, w)
				var y := fposmod(_zufall(i + 500) * h + zeit * (700.0 + 200.0 * _zufall(i + 900)), h)
				draw_rect(Rect2(snappedf(x, P), snappedf(y, P), P, P * 4), Color(0.7, 0.76, 0.82, 0.4))
			draw_rect(Rect2(0, 0, w, h), Color(0.1, 0.13, 0.18, 0.18))
		"nebel":
			var t := nebel_textur()
			for lage in 2:
				var x := nebel_x(zeit, lage)
				while x < w:
					draw_texture_rect(t, Rect2(x, 0 if lage == 0 else P * 6, NEBEL_BREITE, h), false)
					x += NEBEL_BREITE
		"kaelte":
			draw_rect(Rect2(0, 0, w, h), Color(0.5, 0.68, 0.95, 0.16))
			var n := 0
			for y in range(0, int(h), P * 2):
				for x in range(0, int(w), P * 2):
					n += 1
					var rand := minf(minf(x, w - x), minf(y, h - y))
					if rand < 56.0 and _zufall(n) > rand / 56.0 + 0.25:
						draw_rect(Rect2(x, y, P * 2, P * 2), Color(0.82, 0.9, 1.0, 0.3))
		"rauschen":
			draw_rect(Rect2(0, 0, w, h), Color(0.25, 0.6, 0.2, 0.09))
			for i in 110:
				var x := snappedf(_zufall(i * 31 + _saat * 977) * w, P)
				var y := snappedf(_zufall(i * 17 + _saat * 131) * h, P)
				draw_rect(Rect2(x, y, P, P), Color(0.55, 0.95, 0.45, 0.3))
