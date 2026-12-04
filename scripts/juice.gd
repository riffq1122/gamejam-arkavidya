class_name Juice
## Game feel helpers: screen shake, particle bursts and big banner text.
## Static functions; the node passed in only hosts the tween / particles / banner.

const SHAKE_SMALL: float = 6.0
const SHAKE_BIG: float = 14.0
const SHAKE_TIME: float = 0.25
const BURST_LIFETIME: float = 0.7
const BANNER_FONT_SIZE: int = 72
## Above the HUD and its overlays.
const BANNER_LAYER: int = 5


## Shakes the kitchen. The HUD sits on its own CanvasLayer, so it stays still.
static func shake(host: Node, strength: float = SHAKE_SMALL, duration: float = SHAKE_TIME) -> void:
	var viewport: Viewport = host.get_viewport()
	host.create_tween().tween_method(
			func(left: float) -> void:
				var offset: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
				viewport.canvas_transform = Transform2D(0.0, offset * strength * left),
			1.0, 0.0, duration)


## A one-shot puff of square particles at a world position that fades out.
## Positive gravity makes pieces fly up and fall (confetti, chopped bits); negative makes smoke rise.
static func burst(host: Node, at: Vector2, color: Color, amount: int = 16, speed: float = 260.0,
		gravity: float = 700.0) -> void:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = amount
	particles.lifetime = BURST_LIFETIME
	particles.direction = Vector2.UP
	particles.spread = 70.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector2(0.0, gravity)
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 8.0
	var fade: Gradient = Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	particles.color_ramp = fade
	particles.z_index = 20
	host.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	# process_always = false: a pause doesn't free the burst halfway.
	host.get_tree().create_timer(BURST_LIFETIME + 0.2, false).timeout.connect(particles.queue_free)


## Big text that pops in at the centre of the screen, stays a moment and fades out.
static func banner(host: Node, text: String, color: Color = Color.WHITE, hold: float = 1.0) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = BANNER_LAYER
	host.add_child(layer)
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", BANNER_FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_constant_override(&"outline_size", 14)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.pivot_offset = label.get_viewport_rect().size / 2.0
	label.scale = Vector2.ONE * 0.3
	label.modulate.a = 0.0
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 1.0, 0.2)
	tween.chain().tween_interval(hold)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(layer.queue_free)
