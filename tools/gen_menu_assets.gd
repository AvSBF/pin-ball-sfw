extends SceneTree

const OUT_DIR := "res://Sprites/ui"
const SCALE := 4
const BTN_W := 90
const BTN_H := 16
const LOGO_SCALE := 10
const PAD := 2
const BALL_W := 13
const FONT := {
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"W": ["10001", "10001", "10001", "10001", "10101", "10101", "01010"],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for state in ["normal", "hover", "pressed", "disabled"]:
		print("button ", state, " err=", _generate_button(state))
	print("logo err=", _generate_logo())
	print("heart err=", _generate_heart())
	print("card err=", _generate_card())
	print("table err=", _generate_table())
	quit()


func _generate_card() -> Error:
	var s := 50
	var body := {}
	for y in s:
		for x in s:
			var edge := x < 3 or y < 3 or x > s - 4 or y > s - 4
			var color := Color(0.02, 0.02, 0.04)
			if not edge:
				color = Color(0.07, 0.09, 0.16)
				if y < 7:
					color = Color(0.13, 0.17, 0.28)
				elif y > s - 8:
					color = Color(0.04, 0.05, 0.1)
			body[Vector2i(x, y)] = color
	var image := Image.create_empty(s * SCALE, s * SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var outline := Color(0.02, 0.02, 0.04)
	for x in s:
		for y in s:
			var here := body.has(Vector2i(x, y))
			var near := false
			if not here:
				for ox in range(-1, 2):
					for oy in range(-1, 2):
						if body.has(Vector2i(x + ox, y + oy)):
							near = true
							break
					if near:
						break
			var color := Color(0, 0, 0, 0)
			if here:
				color = body[Vector2i(x, y)]
			elif near:
				color = outline
			if color.a <= 0.0:
				continue
			for py in SCALE:
				for px in SCALE:
					image.set_pixel(x * SCALE + px, y * SCALE + py, color)
	return image.save_png("%s/card.png" % OUT_DIR)


func _generate_table() -> Error:
	var w := 180
	var h := 108
	var top_face := {}
	var front_face := {}
	for y in h:
		for x in w:
			if y < 48:
				var t := float(y) / 47.0
				var left := lerpf(30.0, 6.0, t)
				var right := lerpf(150.0, 174.0, t)
				if float(x) >= left and float(x) <= right:
					var shade := 1.0 - t * 0.25
					var color := Color(0.1 * shade, 0.18 * shade, 0.3 * shade)
					if y <= 1:
						color = Color(0.16, 0.28, 0.44)
					elif y >= 46:
						color = Color(0.05, 0.08, 0.15)
					top_face[Vector2i(x, y)] = color
			elif x >= 6 and x <= 174:
				var shade := 1.0 - float(y - 48) / 60.0 * 0.35
				var color := Color(0.06 * shade, 0.09 * shade, 0.17 * shade)
				if y == 48:
					color = Color(0.02, 0.03, 0.06)
				front_face[Vector2i(x, y)] = color
	var image := Image.create_empty(w * SCALE, h * SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var outline := Color(0.02, 0.02, 0.04)
	for x in w:
		for y in h:
			var here := top_face.has(Vector2i(x, y)) or front_face.has(Vector2i(x, y))
			var near := false
			if not here:
				for ox in range(-1, 2):
					for oy in range(-1, 2):
						if top_face.has(Vector2i(x + ox, y + oy)) \
								or front_face.has(Vector2i(x + ox, y + oy)):
							near = true
							break
					if near:
						break
			var color := Color(0, 0, 0, 0)
			if top_face.has(Vector2i(x, y)):
				color = top_face[Vector2i(x, y)]
			elif front_face.has(Vector2i(x, y)):
				color = front_face[Vector2i(x, y)]
			elif near:
				color = outline
			if color.a <= 0.0:
				continue
			for py in SCALE:
				for px in SCALE:
					image.set_pixel(x * SCALE + px, y * SCALE + py, color)
	return image.save_png("%s/table.png" % OUT_DIR)


func _generate_heart() -> Error:
	var w := 16
	var h := 14
	var body := {}
	for y in h:
		for x in w:
			var nx := (float(x) + 0.5 - float(w) * 0.5) * 2.5 / float(w)
			var ny := 1.32 - (float(y) + 0.5) * 2.7 / float(h)
			var value := pow(nx * nx + ny * ny - 1.0, 3.0) \
					- nx * nx * ny * ny * ny
			if value > 0.0:
				continue
			var color := Color(0.85, 0.2, 0.25)
			if nx > 0.35 or ny < -0.5:
				color = Color(0.6, 0.1, 0.16)
			elif nx < -0.3 and ny > 0.1:
				color = Color(1.0, 0.5, 0.55)
			body[Vector2i(x, y)] = color
	var image := Image.create_empty(w * SCALE, h * SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var outline := Color(0.04, 0.02, 0.03)
	for x in w:
		for y in h:
			var here := body.has(Vector2i(x, y))
			var near := false
			if not here:
				for ox in range(-1, 2):
					for oy in range(-1, 2):
						if body.has(Vector2i(x + ox, y + oy)):
							near = true
							break
					if near:
						break
			var color := Color(0, 0, 0, 0)
			if here:
				color = body[Vector2i(x, y)]
			elif near:
				color = outline
			if color.a <= 0.0:
				continue
			for py in SCALE:
				for px in SCALE:
					image.set_pixel(x * SCALE + px, y * SCALE + py, color)
	return image.save_png("%s/heart.png" % OUT_DIR)


func _button_palette(state: String) -> Dictionary:
	match state:
		"hover":
			return {
				"border": Color(0.55, 0.9, 1.0),
				"highlight": Color(0.75, 1.0, 1.0),
				"top": Color(0.15, 0.22, 0.36),
				"bottom": Color(0.09, 0.13, 0.22),
				"shadow": Color(0.05, 0.06, 0.12),
			}
		"pressed":
			return {
				"border": Color(0.75, 1.0, 1.0),
				"highlight": Color(0.6, 0.95, 1.0),
				"top": Color(0.08, 0.11, 0.19),
				"bottom": Color(0.13, 0.19, 0.3),
				"shadow": Color(0.05, 0.06, 0.12),
			}
		"disabled":
			return {
				"border": Color(0.3, 0.33, 0.4),
				"highlight": Color(0.36, 0.4, 0.48),
				"top": Color(0.08, 0.09, 0.12),
				"bottom": Color(0.05, 0.06, 0.09),
				"shadow": Color(0.03, 0.03, 0.05),
			}
		_:
			return {
				"border": Color(0.32, 0.58, 0.9),
				"highlight": Color(0.55, 0.85, 1.0),
				"top": Color(0.1, 0.14, 0.24),
				"bottom": Color(0.055, 0.075, 0.14),
				"shadow": Color(0.03, 0.04, 0.08),
			}


func _generate_button(state: String) -> Error:
	var pal := _button_palette(state)
	var border: Color = pal["border"]
	var highlight: Color = pal["highlight"]
	var top: Color = pal["top"]
	var bottom: Color = pal["bottom"]
	var shadow: Color = pal["shadow"]
	var image := Image.create_empty(BTN_W * SCALE, BTN_H * SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in BTN_H:
		for x in BTN_W:
			var color := top
			if y == 0 or y == BTN_H - 1 or x == 0 or x == BTN_W - 1:
				color = border
			elif y == 1:
				color = shadow if state == "pressed" else highlight
			elif y == BTN_H - 2:
				color = highlight if state == "pressed" else shadow
			else:
				var t := float(y - 2) / float(BTN_H - 5)
				color = top.lerp(bottom, t)
			for py in SCALE:
				for px in SCALE:
					image.set_pixel(x * SCALE + px, y * SCALE + py, color)
	return image.save_png("%s/button_%s.png" % [OUT_DIR, state])


func _generate_logo() -> Error:
	var text := "PINBALL-SFW"
	var text_w := text.length() * 6 - 1
	var w := PAD + BALL_W + text_w + PAD
	var h := PAD + 7 + PAD + 1
	var body := {}
	var cursor := PAD + BALL_W
	for i in text.length():
		var glyph: Array = FONT[text[i]]
		for gy in 7:
			var row: String = glyph[gy]
			for gx in 5:
				if row[gx] != "1":
					continue
				var t := float(gy) / 6.0
				var color := Color(0.9, 0.97, 1.0).lerp(Color(0.3, 0.6, 1.0), t)
				if gy == 0:
					color = Color(0.95, 1.0, 1.0)
				elif gy == 6:
					color = Color(0.22, 0.45, 0.8)
				body[Vector2i(cursor + gx, PAD + gy)] = color
		cursor += 6
	for by in 11:
		for bx in 11:
			var dx := float(bx) - 5.0
			var dy := float(by) - 5.0
			var dist := sqrt(dx * dx + dy * dy)
			if dist > 5.4:
				continue
			var color := Color(0.82, 0.18, 0.22)
			if dist > 4.3:
				color = Color(0.5, 0.08, 0.12)
			elif dx < -1.0 and dy < -1.0 and dist < 3.6:
				color = Color(1.0, 0.6, 0.6)
			body[Vector2i(PAD + bx, PAD + by)] = color
	var image := Image.create_empty(w * LOGO_SCALE, h * LOGO_SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var outline := Color(0.03, 0.05, 0.1)
	var shadow := Color(0.02, 0.03, 0.06, 0.85)
	for x in w:
		for y in h:
			var here := body.has(Vector2i(x, y))
			var near := false
			if not here:
				for ox in range(-1, 2):
					for oy in range(-1, 2):
						if body.has(Vector2i(x + ox, y + oy)):
							near = true
							break
					if near:
						break
			var color := Color(0, 0, 0, 0)
			if here:
				color = body[Vector2i(x, y)]
			elif near:
				color = outline
			elif body.has(Vector2i(x - 1, y - 1)):
				color = shadow
			if color.a <= 0.0:
				continue
			for py in LOGO_SCALE:
				for px in LOGO_SCALE:
					image.set_pixel(x * LOGO_SCALE + px, y * LOGO_SCALE + py, color)
	return image.save_png("%s/logo.png" % OUT_DIR)
