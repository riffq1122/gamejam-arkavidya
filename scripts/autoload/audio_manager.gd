extends Node
## Autoload "AudioManager": named sound effects and music, plus the bus volume used by the menus.
## Adding a sound = dropping a file named after its slot into res://assets/audio/sfx/ or
## res://assets/audio/music/ (.ogg, .wav or .mp3), e.g. sfx/chop.wav. A slot without a file is silent,
## so the game runs fine with no audio at all. Order, serve, shift and button sounds are hooked here
## through signals; stations and the player call play_sfx() themselves.

const SFX_DIR: String = "res://assets/audio/sfx/"
const MUSIC_DIR: String = "res://assets/audio/music/"
const EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"Sound Effect"
## How many sound effects can play at the same time.
const SFX_VOICES: int = 8

## Every sound effect slot (file name without extension) and when it plays.
const SFX: Dictionary = {
	&"pickup": "Ambil item / piring",
	&"place": "Taruh item di stasiun atau piring",
	&"trash": "Buang ke tempat sampah",
	&"chop": "Satu potongan (minigame potong)",
	&"chop_miss": "Potongan salah urutan",
	&"mash": "Satu tekanan mash",
	&"prep_done": "Minigame potong selesai",
	&"mash_done": "Minigame mash selesai",
	&"cook_start": "Bahan mulai digoreng / direbus",
	&"pot_add": "Bahan dimasukkan ke panci Rebus",
	&"cook_warning": "Hampir gosong / tumpah",
	&"burnt": "Gosong / tumpah",
	&"pour": "Mulai menuang minuman",
	&"order_new": "Tiket pesanan baru",
	&"boss_talk": "Bos memberi permintaan",
	&"order_hurry": "Kesabaran pelanggan hampir habis",
	&"order_expired": "Pelanggan pergi",
	&"serve_base": "Sajian sesuai resep",
	&"serve_boss": "Sajian versi bos",
	&"serve_drink": "Minuman diantar",
	&"serve_wrong": "Sajian salah",
	&"shift_pass": "Shift lulus",
	&"shift_fail": "Shift gagal",
	&"ui_click": "Klik tombol",
	&"shift_last_seconds": "Shift tinggal 30 detik",
	&"new_recipes": "Kartu \"Resep baru hari ini!\" muncul",
	&"step": "Langkah kaki pemain",
}
## Looping sound effect slots, played by a station for as long as it cooks (same sfx folder).
## Use .ogg or .mp3 (set to loop here); .wav needs looping set in its import settings.
const LOOPS: Dictionary = {
	&"fry_loop": "Desis selama ada makanan di teflon",
	&"boil_loop": "Air mendidih selama ada bahan di panci",
}
## Every music slot. Use .ogg or .mp3 (they are set to loop); .wav needs looping set in its import settings.
const MUSIC: Dictionary = {
	&"menu": "Main menu",
	&"flute2": "Selama shift di dapur",
	&"rusuh": "Di dapur selama ada tiket pelanggan spesial (pejabat / food vlogger)",
}

## Loaded streams by folder + slot; null when the slot has no file.
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _music: AudioStreamPlayer = AudioStreamPlayer.new()
var _music_track: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # button clicks in the pause menu still sound
	for i: int in SFX_VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_voices.append(voice)
	_music.bus = MUSIC_BUS
	add_child(_music)
	OrderManager.order_added.connect(_on_order_added)
	OrderManager.order_served.connect(_on_order_served)
	OrderManager.order_expired.connect(play_sfx.bind(&"order_expired").unbind(1))
	GameState.game_over.connect(_on_game_over)
	GameState.day_started.connect(_on_day_started)
	get_tree().node_added.connect(_on_node_added)
	# The first scene entered the tree before this _ready ran, so its buttons need hooking now.
	for button: Node in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(button)


## Plays a sound effect slot. pitch_variation (e.g. 0.1) randomises the pitch so repeats sound less flat.
## Returns the voice playing it (null when the slot has no file), for a caller that may cut it short.
func play_sfx(slot: StringName, pitch_variation: float = 0.0) -> AudioStreamPlayer:
	assert(SFX.has(slot), "AudioManager: unknown sfx slot '%s'" % slot)
	var stream: AudioStream = _load(SFX_DIR, slot)
	if stream == null:
		return null
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = stream
	voice.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	voice.play()
	return voice


## Stops a voice play_sfx returned, unless the pool already reused it for another sound.
func stop_sfx(voice: AudioStreamPlayer, slot: StringName) -> void:
	if voice != null and voice.stream == _load(SFX_DIR, slot):
		voice.stop()


## A player for a looping slot: add it as a child, then play() / stop() it. Silent when the slot has no file.
## Being a child of the station, it pauses with the game.
func make_loop(slot: StringName) -> AudioStreamPlayer:
	assert(LOOPS.has(slot), "AudioManager: unknown loop slot '%s'" % slot)
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = SFX_BUS
	player.stream = _load(SFX_DIR, slot)
	if player.stream != null and "loop" in player.stream:
		player.stream.set("loop", true)
	return player


## Starts a music slot (looping). Calling it again with the track already playing does nothing.
func play_music(track: StringName) -> void:
	assert(MUSIC.has(track), "AudioManager: unknown music slot '%s'" % track)
	if track == _music_track and _music.playing:
		return
	_music_track = track
	var stream: AudioStream = _load(MUSIC_DIR, track)
	_music.stream = stream
	if stream == null:
		_music.stop()
		return
	if "loop" in stream:
		stream.set("loop", true)
	_music.play()


func stop_music() -> void:
	_music.stop()
	_music_track = &""


## Bus volume, 0.0 - 1.0 (linear, what the sliders show).
func get_volume(bus_name: StringName) -> float:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Audio bus '%s' not found (see the Audio tab at the bottom of the editor)." % bus_name)
		return 1.0
	return AudioServer.get_bus_volume_linear(bus_index)


func set_volume(value: float, bus_name: StringName) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Audio bus '%s' not found (see the Audio tab at the bottom of the editor)." % bus_name)
		return
	AudioServer.set_bus_volume_linear(bus_index, value)
	AudioServer.set_bus_mute(bus_index, value <= 0.0)


## The file for a slot, looked up once per slot; null when there is none.
func _load(dir: String, slot: StringName) -> AudioStream:
	var key: String = dir + slot
	if not _streams.has(key):
		_streams[key] = null
		for extension: String in EXTENSIONS:
			var path: String = "%s%s.%s" % [dir, slot, extension]
			if ResourceLoader.exists(path):
				_streams[key] = load(path)
				break
	return _streams[key]


func _on_order_added(order: Order) -> void:
	play_sfx(&"order_new")
	if order.modifier != null:
		play_sfx(&"boss_talk")


func _on_order_served(_order: Order, result: Order.Result, _items: Array[Item]) -> void:
	match result:
		Order.Result.BOSS:
			play_sfx(&"serve_boss")
		Order.Result.BASE:
			play_sfx(&"serve_base")
		Order.Result.DRINK:
			play_sfx(&"serve_drink")
		_:
			play_sfx(&"serve_wrong")


func _on_game_over(_reason: String) -> void:
	stop_music()
	play_sfx(&"shift_fail")


## Endless run: a day survived, the next one starts.
func _on_day_started() -> void:
	play_sfx(&"shift_pass")


## Every button in every scene clicks, without each menu wiring it up.
func _on_node_added(node: Node) -> void:
	if not node is BaseButton:
		return
	var click: Callable = play_sfx.bind(&"ui_click")
	if not (node as BaseButton).pressed.is_connected(click): # a moved node enters the tree again
		(node as BaseButton).pressed.connect(click)
