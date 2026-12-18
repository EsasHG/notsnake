extends VBoxContainer

@onready var achievements_button: AudioButton = $DoubleButtons/Left/AchievementsButton
@onready var leaderboards_button: AudioButton = $DoubleButtons/Right/LeaderboardsButton

@onready var consent_form_button: LinkButton = $ConsentFormButton
@onready var gameplay_settings: VBoxContainer = $"../GameplaySettings"
@onready var sound_settings: VBoxContainer = $"../SoundSettings"
@onready var save_settings: VBoxContainer = $"../SaveSettings"

const LANGUAGE_SELECT_MENU = preload("uid://cy0to6qw5b3n2")
const DEBUG_SETTINGS_CONTAINER = preload("uid://d0dfdlrxfu8iw")
const CLOUD_MENU = preload("uid://kyb2ynbcw74p")
const CREDITS = preload("uid://chpsai0xuu3vn")
var _changes_made = false
var _debug_press_count = 0
var timer : Timer


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	if OS.has_feature("mobile") and GameSettings.userAuthenticated:
		achievements_button.visible = true
		leaderboards_button.visible = true
	else:
		achievements_button.visible = false
		leaderboards_button.visible = false
	if GameSettings.adManager and GameSettings.age_group >= AdManager.AGE_GROUP.UNDER_16 :
		consent_form_button.visible = true
	else:
		consent_form_button.visible = false
		
	UINavigator.add_callable(_on_back)
	visible = true
	gameplay_settings.visible = false
	sound_settings.visible = false
	save_settings.visible = false


func _on_music_mute_toggled(toggled_on: bool) -> void:
	GameSettings.setMusicMuted(toggled_on)
	_changes_made = true


func _on_sfx_mute_toggled(toggled_on: bool) -> void:
	GameSettings.setSFXMuted(toggled_on)
	_changes_made = true


func _on_achievements_button_pressed() -> void:
	AchievementManager.show_achievements()


func _on_leaderboards_button_pressed() -> void:
	LeaderboardManager.show_all_leaderboards()


func _on_visibility_changed():
	if OS.has_feature("mobile"):
		achievements_button.visible = GameSettings.userAuthenticated
		leaderboards_button.visible = GameSettings.userAuthenticated


func _on_back() -> void:
	if _changes_made:
		SaveManager.save_game()
	#UINavigator.back()


func _on_debug_settings_pressed() -> void:
	UINavigator.open_from_scene(DEBUG_SETTINGS_CONTAINER)


func _on_credits_pressed() -> void:
	UINavigator.open_from_scene(CREDITS)


func _on_consent_form_button_pressed() -> void:
	if GameSettings.adManager:
		GameSettings.adManager.show_consent_form()


func _on_language_select_pressed() -> void:
	UINavigator.open_from_scene(LANGUAGE_SELECT_MENU)


func _on_button_pressed() -> void:
	if !timer:
		timer = Timer.new()
		timer.timeout.connect(func():
			_debug_press_count = 0
			timer.queue_free()
			)
		add_child(timer)
	_debug_press_count +=1
	print("Presses: ", _debug_press_count, " Time left: ", timer.time_left)
	timer.start.call_deferred(0.35)


func _on_confirm_debug_pressed() -> void:
	if _debug_press_count == 5:
		UINavigator.open_from_scene(DEBUG_SETTINGS_CONTAINER)


func _on_gameplay_pressed() -> void:
	visible = false
	UINavigator.open(gameplay_settings,false,false,_submenu_back.bind(gameplay_settings))


func _on_audio_pressed() -> void:
	visible = false
	UINavigator.open(sound_settings,false,false,_submenu_back.bind(sound_settings))


func _on_saves_pressed() -> void:
	visible = false
	UINavigator.open(save_settings,false,false,_submenu_back.bind(save_settings))


func _submenu_back(submenu) -> void:
	visible = true
	if is_instance_valid(submenu) and submenu._changes_made:
		_changes_made = true
