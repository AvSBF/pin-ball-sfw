class_name Fx
extends CanvasLayer

const SHOCKWAVE_SCRIPT := preload("res://Scripts/shockwave.gd")
const BG_SHADER := preload("res://Shaders/bg_glow.gdshader")

const CONFETTI_PALETTE := [
	Color(1.0, 0.38, 0.44),
	Color(1.0, 0.83, 0.32),
	Color(0.42, 0.86, 0.52),
	Color(0.4, 0.72, 1.0),
	Color(0.78, 0.56, 1.0),
	Color(1.0, 0.62, 0.3),
]
const STAR_PALETTE := [
	Color(1.0, 0.92, 0.55),
	Color(1.0, 1.0, 1.0),
	Color(0.62, 0.85, 1.0),
	Color(1.0, 0.8, 0.35),
]
const HEART_PALETTE := [
	Color(1.0, 0.35, 0.5),
	Color(1.0, 0.58, 0.72),
	Color(0.95, 0.28, 0.42),
	Color(1.0, 0.72, 0.55),
]
const STARS_BG_PALETTE := [
	Color(1.0, 1.0, 1.0, 0.55),
	Color(0.7, 0.85, 1.0, 0.4),
	Color(1.0, 0.9, 0.7, 0.45),
	Color(0.55, 0.7, 1.0, 0.35),
]

@export var confetti_amount := 240
@export var confetti_lifetime := 3.4
@export var coin_amount_min := 6
@export var coin_amount_max := 26

var _confetti: CPUParticles2D
var _coins: CPUParticles2D
var _coin_burst: CPUParticles2D
var _stars_rain: CPUParticles2D
var _hearts: CPUParticles2D
var _sparks: CPUParticles2D
var _spiral: CPUParticles2D
var _flame: CPUParticles2D
var _stars_bg: CPUParticles2D
var _flash: ColorRect
var _flash_tween: Tween
var _coin_tex: GradientTexture2D
var _streak_tex: GradientTexture2D
var _dot_tex: GradientTexture2D
var _star_tex: ImageTexture
var _heart_tex: ImageTexture


func _ready() -> void:
	_coin_tex = _coin_texture()
	_streak_tex = _solid_texture(3, 9)
	_dot_tex = _solid_texture(4, 4)
	_star_tex = _star_texture()
	_heart_tex = _heart_texture()
	_confetti = _build_confetti()
	_coins = _build_rain(_coin_tex, null, 2.2, 380.0, 640.0, 900.0)
	_coins.name = "Coins"
	_coin_burst = _build_coin_burst()
	_stars_rain = _build_rain(_star_tex, _ramp_from_palette(STAR_PALETTE),
			2.6, 280.0, 480.0, 700.0)
	_stars_rain.name = "Stars Rain"
	_hearts = _build_rain(_heart_tex, _ramp_from_palette(HEART_PALETTE),
			3.0, 220.0, 420.0, 620.0)
	_hearts.name = "Hearts"
	_sparks = _build_sparks()
	_spiral = _build_spiral()
	_flame = _build_flame()
	for emitter in [_confetti, _coins, _coin_burst, _stars_rain, _hearts,
			_sparks, _spiral, _flame]:
		add_child(emitter)
	_build_background_stars()
	_build_flash()


func play_confetti() -> void:
	_confetti.amount = _scaled(confetti_amount)
	if _confetti.amount <= 0:
		return
	_reset_emitter(_confetti)


func play_coin_rain(points: int) -> void:
	_coins.amount = _scaled(_points_to_amount(points))
	if _coins.amount <= 0:
		return
	_reset_emitter(_coins)


func play_coin_burst(at: Vector2, points: int) -> void:
	_coin_burst.amount = _scaled(_points_to_amount(points))
	if _coin_burst.amount <= 0:
		return
	_coin_burst.position = at
	_coin_burst.restart()
	_coin_burst.emitting = true


func play_star_rain(points: int) -> void:
	_stars_rain.amount = _scaled(clampi(140 + points / 6, 140, 240))
	if _stars_rain.amount <= 0:
		return
	_reset_emitter(_stars_rain)


func play_heart_rain(points: int) -> void:
	_hearts.amount = _scaled(clampi(140 + points / 6, 140, 240))
	if _hearts.amount <= 0:
		return
	_reset_emitter(_hearts)


func _scaled(amount: int) -> int:
	return maxi(int(float(amount) * Save.effects_scale), 0)


func play_sparks(at: Vector2, color: Color) -> void:
	_sparks.position = at
	_sparks.color = color
	_sparks.restart()
	_sparks.emitting = true


func play_spiral(at: Vector2, color: Color, inward: bool) -> void:
	_spiral.position = at
	_spiral.color = color
	_spiral.radial_accel_min = -520.0 if inward else 520.0
	_spiral.radial_accel_max = -260.0 if inward else 260.0
	_spiral.restart()
	_spiral.emitting = true


func play_flame(at: Vector2) -> void:
	_flame.position = at
	_flame.restart()
	_flame.emitting = true


func play_flash(color: Color, strength: float) -> void:
	_flash.color = Color(color.r, color.g, color.b, clampf(strength, 0.0, 0.6))
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_shockwave(at: Vector2, target_radius: float, color: Color,
		width := 8.0) -> void:
	var ring: Node2D = SHOCKWAVE_SCRIPT.new()
	ring.name = "Shockwave"
	ring.position = at
	ring.set("radius", 12.0)
	ring.set("color", Color(color.r, color.g, color.b, 0.95))
	ring.set("width", width)
	add_child(ring)
	ring.call("play", target_radius, 0.45)


func _points_to_amount(points: int) -> int:
	return clampi(4 + points / 60, coin_amount_min, coin_amount_max)


func _reset_emitter(emitter: CPUParticles2D) -> void:
	var width := get_viewport().get_visible_rect().size.x
	emitter.position = Vector2(width * 0.5, -40.0)
	emitter.emission_rect_extents = Vector2(width * 0.5 + 60.0, 10.0)
	emitter.restart()
	emitter.emitting = true


func _build_confetti() -> CPUParticles2D:
	var confetti := CPUParticles2D.new()
	confetti.name = "Confetti"
	confetti.texture = _solid_texture(6, 12)
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = confetti_amount
	confetti.lifetime = confetti_lifetime
	confetti.explosiveness = 0.12
	confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.emission_rect_extents = Vector2(700.0, 8.0)
	confetti.direction = Vector2(0.0, 1.0)
	confetti.spread = 16.0
	confetti.initial_velocity_min = 140.0
	confetti.initial_velocity_max = 290.0
	confetti.gravity = Vector2(0.0, 360.0)
	confetti.angular_velocity_min = -420.0
	confetti.angular_velocity_max = 420.0
	confetti.scale_amount_min = 0.8
	confetti.scale_amount_max = 1.5
	confetti.color_ramp = _fade_ramp(0.72)
	confetti.color_initial_ramp = _ramp_from_palette(CONFETTI_PALETTE)
	return confetti


func _build_rain(texture: Texture2D, initial_ramp: Gradient, life: float,
		velocity_min: float, velocity_max: float, gravity: float) -> CPUParticles2D:
	var emitter := CPUParticles2D.new()
	emitter.texture = texture
	emitter.emitting = false
	emitter.one_shot = true
	emitter.amount = coin_amount_max
	emitter.lifetime = life
	emitter.explosiveness = 0.15
	emitter.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emitter.emission_rect_extents = Vector2(700.0, 10.0)
	emitter.direction = Vector2(0.0, 1.0)
	emitter.spread = 10.0
	emitter.initial_velocity_min = velocity_min
	emitter.initial_velocity_max = velocity_max
	emitter.gravity = Vector2(0.0, gravity)
	emitter.angular_velocity_min = -400.0
	emitter.angular_velocity_max = 400.0
	emitter.scale_amount_min = 0.7
	emitter.scale_amount_max = 1.2
	emitter.color_ramp = _fade_ramp(0.78)
	if initial_ramp != null:
		emitter.color_initial_ramp = initial_ramp
	return emitter


func _build_coin_burst() -> CPUParticles2D:
	var coins := CPUParticles2D.new()
	coins.name = "Coin Burst"
	coins.texture = _coin_tex
	coins.emitting = false
	coins.one_shot = true
	coins.amount = coin_amount_max
	coins.lifetime = 1.15
	coins.explosiveness = 0.8
	coins.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	coins.emission_sphere_radius = 10.0
	coins.direction = Vector2(0.0, -1.0)
	coins.spread = 80.0
	coins.initial_velocity_min = 280.0
	coins.initial_velocity_max = 560.0
	coins.gravity = Vector2(0.0, 1300.0)
	coins.angular_velocity_min = -720.0
	coins.angular_velocity_max = 720.0
	coins.scale_amount_min = 0.7
	coins.scale_amount_max = 1.3
	coins.color_ramp = _fade_ramp(0.7)
	return coins


func _build_sparks() -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.name = "Sparks"
	sparks.texture = _streak_tex
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 14
	sparks.lifetime = 0.5
	sparks.explosiveness = 0.9
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 6.0
	sparks.direction = Vector2(0.0, -1.0)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 260.0
	sparks.initial_velocity_max = 620.0
	sparks.gravity = Vector2(0.0, 900.0)
	sparks.angular_velocity_min = -540.0
	sparks.angular_velocity_max = 540.0
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 0.9
	sparks.color = Color(1.0, 0.88, 0.45)
	sparks.color_ramp = _fade_ramp(0.4)
	return sparks


func _build_spiral() -> CPUParticles2D:
	var spiral := CPUParticles2D.new()
	spiral.name = "Spiral"
	spiral.texture = _dot_tex
	spiral.emitting = false
	spiral.one_shot = true
	spiral.amount = 30
	spiral.lifetime = 0.55
	spiral.explosiveness = 0.7
	spiral.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	spiral.emission_sphere_radius = 46.0
	spiral.direction = Vector2(0.0, -1.0)
	spiral.spread = 180.0
	spiral.initial_velocity_min = 20.0
	spiral.initial_velocity_max = 70.0
	spiral.radial_accel_min = -520.0
	spiral.radial_accel_max = -260.0
	spiral.tangential_accel_min = 420.0
	spiral.tangential_accel_max = 760.0
	spiral.scale_amount_min = 0.5
	spiral.scale_amount_max = 1.0
	spiral.color = Color(0.72, 0.5, 1.0)
	spiral.color_ramp = _fade_ramp(0.35)
	return spiral


func _build_flame() -> CPUParticles2D:
	var flame := CPUParticles2D.new()
	flame.name = "Flame"
	flame.texture = _dot_tex
	flame.emitting = false
	flame.one_shot = true
	flame.amount = 20
	flame.lifetime = 0.4
	flame.explosiveness = 0.7
	flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 10.0
	flame.direction = Vector2(0.0, -1.0)
	flame.spread = 28.0
	flame.initial_velocity_min = 220.0
	flame.initial_velocity_max = 460.0
	flame.gravity = Vector2(0.0, -160.0)
	flame.scale_amount_min = 0.5
	flame.scale_amount_max = 1.1
	flame.color = Color(1.0, 0.62, 0.25)
	flame.color_ramp = _fade_ramp(0.3)
	return flame


func _build_background_stars() -> void:
	_stars_bg = CPUParticles2D.new()
	_stars_bg.name = "Stars"
	_stars_bg.texture = _dot_tex
	_stars_bg.amount = 110
	_stars_bg.lifetime = 8.0
	_stars_bg.preprocess = 6.0
	_stars_bg.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_stars_bg.emission_rect_extents = Vector2(1300.0, 520.0)
	_stars_bg.position = Vector2(640.0, 340.0)
	_stars_bg.direction = Vector2(0.0, 1.0)
	_stars_bg.spread = 12.0
	_stars_bg.initial_velocity_min = 6.0
	_stars_bg.initial_velocity_max = 22.0
	_stars_bg.gravity = Vector2.ZERO
	_stars_bg.scale_amount_min = 0.6
	_stars_bg.scale_amount_max = 1.4
	_stars_bg.color_ramp = _twinkle_ramp()
	_stars_bg.color_initial_ramp = _ramp_from_palette(STARS_BG_PALETTE)
	var background := CanvasLayer.new()
	background.name = "Background"
	background.layer = -1
	add_child(background)
	_build_glow_panel(background)
	background.add_child(_stars_bg)


func _build_glow_panel(parent: CanvasLayer) -> void:
	var rect := ColorRect.new()
	rect.name = "Glow"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = BG_SHADER
	rect.material = material
	parent.add_child(rect)


func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


func _fade_ramp(start: float) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, start, 1.0])
	gradient.colors = PackedColorArray([
			Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	return gradient


func _twinkle_ramp() -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.82, 1.0])
	gradient.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.0),
			Color.WHITE,
			Color.WHITE,
			Color(1.0, 1.0, 1.0, 0.0)])
	return gradient


func _ramp_from_palette(palette: Array) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	var count := palette.size()
	for i in count:
		var color: Color = palette[i]
		offsets.append(float(i) / float(count))
		offsets.append((float(i) + 1.0) / float(count) - 0.0001)
		colors.append(color)
		colors.append(color)
	gradient.offsets = offsets
	gradient.colors = colors
	return gradient


func _solid_texture(width: int, height: int) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = width
	texture.height = height
	return texture


func _coin_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 0.86, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 0.96, 0.7),
		Color(1.0, 0.83, 0.28),
		Color(0.86, 0.62, 0.14),
		Color(0.72, 0.5, 0.1, 0.9),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 24
	texture.height = 24
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _star_texture() -> ImageTexture:
	var size := 24
	var center := Vector2(size, size) * 0.5 - Vector2(0.5, 0.5)
	var verts := PackedVector2Array()
	for i in 10:
		var angle := -PI * 0.5 + float(i) * PI / 5.0
		var radius := 10.5 if i % 2 == 0 else 4.6
		verts.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in size:
		for x in size:
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), verts):
				image.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(image)


func _heart_texture() -> ImageTexture:
	var size := 24
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in size:
		for x in size:
			var nx := (float(x) - 11.5) / 8.0
			var ny := -(float(y) - 11.5) / 8.0 - 0.15
			var value := pow(nx * nx + ny * ny - 1.0, 3.0) \
					- nx * nx * ny * ny * ny
			if value <= 0.0:
				image.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(image)
