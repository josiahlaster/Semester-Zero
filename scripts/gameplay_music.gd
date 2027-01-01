extends AudioStreamPlayer

const SWITCH_SOUNDS := [
	preload("res://assets/Music/Switches/Backspin.wav"),
	preload("res://assets/Music/Switches/Chirp.wav"),
	preload("res://assets/Music/Switches/Cuts.wav"),
	preload("res://assets/Music/Switches/Flare.wav"),
]

const HISTORY_PATH := "user://gameplay_music.cfg"
const FADE_SECONDS := 0.65
const TARGET_LUFS := -27.0
# Integrated loudness of the original MP3s. Apply the gain at playback.
const TRACK_LUFS := {
	"656062.mp3": -9.4,
	"656063.mp3": -10.7,
	"656069.mp3": -8.1,
	"656076.mp3": -8.8,
	"vaitsez-game-gaming-trap-music-570137.mp3": -9.4,
	"vaitsez-hip-hop-hip-hop-beat-645011.mp3": -9.0,
	"vaitsez.mp3": -8.1,
}

var _history := ConfigFile.new()
var _remaining: Array = []
var _fade: Tween
var _fading_out := false
var _after_fade: Callable
var _switches: Array = []
var _switch_player := AudioStreamPlayer.new()
var _has_gameplay_track := false

func _ready() -> void:
	# The notebook pauses the room, but the soundtrack should keep playing.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if FileAccess.file_exists(HISTORY_PATH):
		_history.load(HISTORY_PATH)
	_switch_player.name = "DJSwitch"
	_switch_player.volume_db = -6.0
	add_child(_switch_player)

func start_menu() -> void:
	# Ready loops at the stream level, outside the gameplay shuffle and history.
	_has_gameplay_track = false
	_switch_player.stop()
	set_process(false)
	if _fade:
		_fade.kill()
	_after_fade = Callable()
	_stop_track()
	_fade_in(preload("res://assets/Music/Ready.mp3"), -15.8)

func start_level(player: Node) -> void:
	# Player enters the tree once per playable room, including direct editor runs.
	player.died.connect(fade_out)
	player.respawned.connect(_play_next)
	player.tree_exiting.connect(fade_out)
	_play_next(player.get_parent().name)

func _stop_track() -> void:
	stop()
	stream = null
	_fading_out = false
	if _after_fade.is_valid():
		var next := _after_fade
		_after_fade = Callable()
		next.call()

func _choose_track(level: String) -> String:
	# Start a fresh shuffle for each run. Respawns draw from the same pool.
	if level == "Level1" or _remaining.is_empty():
		_remaining = TRACK_LUFS.keys()
	var choices := _remaining.duplicate()
	choices.erase(_history.get_value("music", "last", ""))
	if not level.is_empty() and choices.size() > 1:
		choices.erase(_history.get_value("openers", level, ""))
	var track: String = choices.pick_random()
	_remaining.erase(track)
	_history.set_value("music", "last", track)
	if not level.is_empty():
		_history.set_value("openers", level, track)
	_history.save(HISTORY_PATH)
	return track

func _process(_delta: float) -> void:
	# Fade before the MP3 ends, even in a long puzzle or notebook session.
	if not playing or stream.get_length() - get_playback_position() <= FADE_SECONDS + 0.1:
		_play_next()

func fade_out(seconds: float = FADE_SECONDS) -> void:
	# Death or a scene change cancels a queued track without restarting the fade.
	_after_fade = Callable()
	if _fading_out:
		return
	set_process(false)
	if _fade:
		_fade.kill()
	if playing:
		_fading_out = true
		_fade = create_tween().set_trans(Tween.TRANS_SINE)
		_fade.tween_property(self, "volume_linear", 0.0, seconds)
		_fade.tween_callback(_stop_track)

func _play_switch() -> void:
	# A separate one-shot over the incoming fade keeps the music itself untouched.
	if _switches.is_empty():
		_switches = SWITCH_SOUNDS.duplicate()
		_switches.shuffle()
		if _switches.back() == _switch_player.stream:
			_switches.reverse()
	_switch_player.stream = _switches.pop_back()
	_switch_player.play()

func _play_next(level: String = "") -> void:
	if playing or _fading_out:
		# An instant respawn or direct scene reload can skip the usual fade.
		fade_out()
		_after_fade = _start_track.bind(level)
	else:
		_start_track(level)

func _start_track(level: String) -> void:
	var track := _choose_track(level)
	_fade_in(load("res://assets/Music/" + track), TRACK_LUFS[track])
	if _has_gameplay_track:
		_play_switch()
	_has_gameplay_track = true
	set_process(true)

func _fade_in(song: AudioStream, loudness: float) -> void:
	stream = song
	volume_linear = 0.0
	play()
	var gain := db_to_linear(TARGET_LUFS - loudness)
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property(self, "volume_linear", gain, 0.85)
