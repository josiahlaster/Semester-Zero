extends AudioStreamPlayer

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

func _ready() -> void:
	# The notebook pauses the room, but the soundtrack should keep playing.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if FileAccess.file_exists(HISTORY_PATH):
		_history.load(HISTORY_PATH)

func start_menu() -> void:
	# Ready loops at the stream level, outside the gameplay shuffle and history.
	set_process(false)
	if _fade:
		_fade.kill()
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
	set_process(false)
	# Cancel pending song changes if a death or scene transition interrupts one.
	if _fade:
		_fade.kill()
	if playing:
		_fade = create_tween().set_trans(Tween.TRANS_SINE)
		_fade.tween_property(self, "volume_linear", 0.0, seconds)
		_fade.tween_callback(_stop_track)

func _play_next(level: String = "") -> void:
	if playing:
		# An instant respawn or direct scene reload can skip the usual fade.
		fade_out()
		_fade.tween_callback(_start_track.bind(level))
	else:
		_start_track(level)

func _start_track(level: String) -> void:
	var track := _choose_track(level)
	_fade_in(load("res://assets/Music/" + track), TRACK_LUFS[track])
	set_process(true)

func _fade_in(song: AudioStream, loudness: float) -> void:
	stream = song
	volume_linear = 0.0
	play()
	var gain := db_to_linear(TARGET_LUFS - loudness)
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property(self, "volume_linear", gain, 0.85)
