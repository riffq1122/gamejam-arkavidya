class_name KitchenLighting
extends Node2D
## Dynamic 2D kitchen lighting + architectural depth (GL Compatibility / WebGL friendly):
## - Subtle CanvasModulate that shifts from crisp morning to warm afternoon rush hour.
## - Overhead ceiling lights, warm boss-window spill, icy-cool open fridge glow, and prep lights.
## - Reactive stove lights on Goreng & Rebus (flickering fire while cooking, pulsing red when almost burnt).
## - Soft wall-to-floor ambient occlusion strip and subtle room vignette so the kitchen never looks flat.

const LIGHT_TEX_SIZE: int = 256

@export var enabled: bool = true
@export var shift_start_ambient: Color = Color(0.84, 0.86, 0.90)
@export var shift_end_ambient: Color = Color(0.90, 0.81, 0.74)
@export var stove_fire_color: Color = Color(1.0, 0.56, 0.20)
@export var stove_warning_color: Color = Color(1.0, 0.22, 0.12)

var _ambient: CanvasModulate = null
var _light_texture: GradientTexture2D = null
var _boss_light: PointLight2D = null
var _fridge_light: PointLight2D = null
var _stoves: Array[CookingStation] = []
var _stove_lights: Array[PointLight2D] = []
var _time: float = 0.0


func _ready() -> void:
	if not enabled:
		return
	_light_texture = _make_radial_texture()
	_add_room_depth()

	_ambient = CanvasModulate.new()
	_ambient.name = &"Ambient"
	_ambient.color = shift_start_ambient
	add_child(_ambient)

	# Warm overhead & environmental lights matched to the new kitchen layout.
	_boss_light = _add_light(&"BossWindowLight", Vector2(960.0, 260.0), Color(1.0, 0.89, 0.70), 0.44, 3.1)
	_add_light(&"CenterLight", Vector2(960.0, 660.0), Color(1.0, 0.96, 0.88), 0.36, 4.4)
	_add_light(&"PrepLight", Vector2(220.0, 820.0), Color(0.98, 0.95, 0.88), 0.28, 3.0)
	_fridge_light = _add_light(&"FridgeLight", Vector2(1660.0, 350.0), Color(0.70, 0.90, 1.0), 0.42, 2.8)
	_add_light(&"StorageLight", Vector2(1660.0, 860.0), Color(0.96, 0.94, 0.88), 0.28, 3.1)

	for node: Node in get_tree().get_nodes_in_group(&"cooking_stations"):
		var station: CookingStation = node as CookingStation
		if station == null:
			continue
		var stove_light: PointLight2D = _add_light(
			StringName("StoveLight_" + station.name),
			station.global_position + Vector2(20.0, -14.0),
			stove_fire_color,
			0.0,
			2.4
		)
		_stoves.append(station)
		_stove_lights.append(stove_light)


func _process(delta: float) -> void:
	if not enabled or _ambient == null:
		return
	_time += delta
	_update_shift_ambient(delta)
	_update_boss_light(delta)
	_update_fridge_light()
	_update_stove_lights(delta)


func _update_shift_ambient(delta: float) -> void:
	var progress: float = 0.0
	if GameState.shift_running and not GameState.days.is_empty():
		var duration: float = GameState.current_day().shift_duration
		if duration > 0.0:
			progress = clampf(1.0 - GameState.time_left / duration, 0.0, 1.0)
	var target_ambient: Color = shift_start_ambient.lerp(shift_end_ambient, progress)
	_ambient.color = _ambient.color.lerp(target_ambient, minf(delta * 2.5, 1.0))


func _update_boss_light(delta: float) -> void:
	if _boss_light == null:
		return
	var target_color: Color = Color(1.0, 0.89, 0.70)
	var target_energy: float = 0.44
	var lean: int = GameState.lean()
	if lean < 0:
		target_color = Color(1.0, 0.64, 0.52)
		target_energy = 0.50 + 0.05 * sin(_time * 4.5)
	elif lean > 0:
		target_color = Color(0.84, 0.84, 0.96)
		target_energy = 0.34
	_boss_light.color = _boss_light.color.lerp(target_color, minf(delta * 4.0, 1.0))
	_boss_light.energy = lerpf(_boss_light.energy, target_energy, minf(delta * 4.0, 1.0))


func _update_fridge_light() -> void:
	if _fridge_light == null:
		return
	# Subtle hum/shimmer from the open refrigerator light.
	_fridge_light.energy = 0.40 + 0.03 * sin(_time * 3.2)


func _update_stove_lights(delta: float) -> void:
	for i: int in _stoves.size():
		var station: CookingStation = _stoves[i]
		if not is_instance_valid(station):
			continue
		var light: PointLight2D = _stove_lights[i]
		var target_energy: float = 0.0
		var target_color: Color = stove_fire_color
		if station.is_warning():
			var pulse: float = 0.5 + 0.5 * sin(_time * 12.0)
			target_color = stove_fire_color.lerp(stove_warning_color, 0.55 + 0.45 * pulse)
			target_energy = 0.64 + 0.36 * pulse
		elif station.is_cooking():
			var flicker: float = 0.5 * sin(_time * 9.5) + 0.5 * sin(_time * 17.3 + 1.4)
			target_energy = 0.54 + 0.09 * flicker
		elif station.is_melting():
			target_energy = 0.28 + 0.04 * sin(_time * 7.0)
		light.color = light.color.lerp(target_color, minf(delta * 10.0, 1.0))
		light.energy = lerpf(light.energy, target_energy, minf(delta * 8.0, 1.0))


## Soft wall-to-floor ambient occlusion shadow along y = 331 so the back wall and floor have clear depth.
func _add_room_depth() -> void:
	var ao_grad: Gradient = Gradient.new()
	ao_grad.offsets = PackedFloat32Array([0.0, 1.0])
	ao_grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.22), Color(0.0, 0.0, 0.0, 0.0)])

	var ao_tex: GradientTexture2D = GradientTexture2D.new()
	ao_tex.width = 4
	ao_tex.height = 48
	ao_tex.fill = GradientTexture2D.FILL_LINEAR
	ao_tex.fill_from = Vector2(0.0, 0.0)
	ao_tex.fill_to = Vector2(0.0, 1.0)
	ao_tex.gradient = ao_grad

	var wall_ao: TextureRect = TextureRect.new()
	wall_ao.name = &"WallFloorAO"
	wall_ao.texture = ao_tex
	wall_ao.position = Vector2(0.0, 331.0)
	wall_ao.size = Vector2(1920.0, 44.0)
	wall_ao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wall_ao.z_index = -4
	add_child(wall_ao)


func _add_light(light_name: StringName, pos: Vector2, light_color: Color, energy: float, light_scale: float) -> PointLight2D:
	var light: PointLight2D = PointLight2D.new()
	light.name = light_name
	light.position = pos
	light.texture = _light_texture
	light.texture_scale = light_scale
	light.color = light_color
	light.energy = energy
	light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(light)
	return light


func _make_radial_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.36),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = LIGHT_TEX_SIZE
	tex.height = LIGHT_TEX_SIZE
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = gradient
	return tex
