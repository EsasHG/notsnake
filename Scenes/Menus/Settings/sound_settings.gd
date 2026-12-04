extends VBoxContainer
const music_mute_icon: Texture2D = preload("uid://dj5ymgtujgle6")
const music_on_icon: Texture2D = preload("uid://dk1jjkosknlgo")
const sfx_mute_icon: Texture2D = preload("uid://n0icqrejpobn")
const sfx_low_icon: Texture2D = preload("uid://ntdvir0chiwn")
const sfx_med_icon: Texture2D = preload("uid://b3ap7e5h232cl")
const sfx_full_icon: Texture2D =preload("uid://cujin12teacdj")

@onready var music_icon: TextureRect = $Music/MusicIcon
@onready var sfx_icon: TextureRect = $SFX/SFXIcon
@onready var music_slider: HSlider = $Music/MusicSlider
@onready var sfx_slider: HSlider = $SFX/SFXSlider
@onready var music_mute: AudioButton = $Music/MusicMute
@onready var sfx_mute: AudioButton = $SFX/SFXMute

@export var streamPlayerName = "UI_Click"
var streamPlayer: AudioStreamPlayer

var _changes_made:bool = false

func _ready() -> void:
	streamPlayer = get_tree().root.find_child(streamPlayerName, true,false)
	music_slider.set_value_no_signal(GameSettings.musicVol*100)
	if GameSettings.musicMuted:
		music_icon.texture = music_mute_icon
		music_mute.set_pressed_no_signal(true)
		music_slider.theme_type_variation = "HSlider_disabled"
	
	sfx_slider.set_value_no_signal(GameSettings.sfxVol*100)
	if GameSettings.sfxMuted:
		sfx_icon.texture = sfx_mute_icon
		sfx_mute.set_pressed_no_signal(true)
		sfx_slider.theme_type_variation = "HSlider_disabled"
				

func _on_music_mute_toggled(toggled_on: bool) -> void:
	GameSettings.setMusicMuted(toggled_on)
	_changes_made = true
	if toggled_on:
		music_icon.texture = music_mute_icon
		music_slider.theme_type_variation = "HSlider_disabled"
	else:
		music_icon.texture = music_on_icon
		music_slider.theme_type_variation = ""
		if GameSettings.musicVol == 0:
			music_slider.value = 50
	
	
func _on_sfx_mute_toggled(toggled_on: bool) -> void:
	GameSettings.setSFXMuted(toggled_on)
	_changes_made = true
	if toggled_on:
		sfx_icon.texture = sfx_mute_icon
		sfx_slider.theme_type_variation = "HSlider_disabled"
	else:
		sfx_icon.texture = sfx_full_icon
		sfx_slider.theme_type_variation = ""
		if GameSettings.sfxVol == 0:
			sfx_slider.value = 50
		


func _on_music_slider_value_changed(value: float) -> void:
	value = value/100.0
	if value <= 0: 
		GameSettings.setMusicMuted(true)
		music_mute.set_pressed_no_signal(true)
		music_icon.texture = music_mute_icon
	else:
		GameSettings.setMusicMuted(false)
		music_mute.set_pressed_no_signal(false)
		music_icon.texture = music_on_icon
		music_slider.theme_type_variation = ""
	GameSettings.setMusicVol(value)
	_changes_made = true
	
	
func _on_sfx_slider_value_changed(value: float) -> void:
	value = value/100.0
	if value <= 0:
		GameSettings.setSFXMuted(true)
		sfx_mute.set_pressed_no_signal(true)
		sfx_icon.texture = sfx_mute_icon
		
	else:
		GameSettings.setSFXMuted(false)
		sfx_mute.set_pressed_no_signal(false)
		sfx_icon.texture = sfx_full_icon
		sfx_slider.theme_type_variation = ""
		
	GameSettings.setSFXVol(value)
	if streamPlayer and !streamPlayer.playing:
		streamPlayer.play()
	_changes_made = true
