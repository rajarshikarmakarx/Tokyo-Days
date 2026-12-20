class_name SpatialAudioController
extends Node3D
## Synthesizes subtle dynamic ambient soundscape (wind, rain, birds/cicadas) and spatial emitters.

const SAMPLE_RATE: float = 22050.0

@onready var _ambience_player: AudioStreamPlayer = $AmbiencePlayer
@onready var _river_player: AudioStreamPlayer3D = $RiverAmbience3D
@onready var _station_player: AudioStreamPlayer3D = $StationAmbience3D

var _playback: AudioStreamGeneratorPlayback = null
var _phase: float = 0.0
var _cicada_phase: float = 0.0
var _lp_state: float = 0.0


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.2
	_ambience_player.stream = gen
	_ambience_player.bus = &"Ambience"
	_ambience_player.volume_db = -22.0
	_ambience_player.play()
	_playback = _ambience_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_avail: int = _playback.get_frames_available()
	if frames_avail <= 0:
		return

	var rain_amt: float = WeatherManager.rain_intensity
	var day_phase: StringName = TimeManager.get_day_phase()
	var is_afternoon: bool = (day_phase == TimeManager.PHASE_AFTERNOON)
	var is_evening: bool = (day_phase == TimeManager.PHASE_EVENING)

	# Keep per-frame fill bounded to avoid spikes.
	var to_fill: int = mini(frames_avail, 1024)
	for _i: int in range(to_fill):
		var white: float = randf_range(-1.0, 1.0)
		# Soft low-passed breeze + crisper rain hiss.
		_lp_state = lerpf(_lp_state, white, 0.04 + rain_amt * 0.25)
		var sample: float = _lp_state * (0.14 + rain_amt * 0.45)

		# Subtle afternoon cicada / evening cricket shimmer when not pouring.
		if rain_amt < 0.4 and (is_afternoon or is_evening):
			_cicada_phase += (4200.0 if is_afternoon else 3600.0) / SAMPLE_RATE
			_phase += (6.0 if is_afternoon else 3.0) / SAMPLE_RATE
			var pulse: float = maxf(0.0, sin(_phase * TAU))
			sample += sin(_cicada_phase * TAU) * 0.018 * pulse

		_playback.push_frame(Vector2(sample, sample))
