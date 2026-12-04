extends PanelContainer
@onready var show_log: AudioButton = $DebugScreen/ShowLog
const NEUTRAL_AGE_SCREEN = preload("uid://emgwix3cnmhe")


func _ready() -> void:
	show_log.set_pressed_no_signal(Logging.isLogWindowVisible())


func _on_show_framerate_toggled(toggled_on: bool) -> void:
	var node = get_tree().root.find_child("FPS_Tracker",true, false)
	node.visible = toggled_on


func _on_show_log_toggled(toggled_on: bool) -> void:
	Logging.showLogWindow(toggled_on)


func _on_unlock_hats_pressed() -> void:
	for key in GlobalInputMap.hats:
		GlobalInputMap.hats[key].unlocked = true


func _on_unlock_maps_pressed() -> void:
	for key in GlobalInputMap.Maps:
		GlobalInputMap.Maps[key].unlocked = true
	var main_menu = get_tree().root.find_child("MainMenu", true,false)
	if not is_instance_valid(main_menu):
		Logging.error("Could not find main menu from debug settings on unlock maps!")
		return
	else:
		main_menu.create_level_buttons()

func _on_unlock_skins_pressed() -> void:
	for dog in GlobalInputMap.dogs:
		for skin in GlobalInputMap.dogs[dog]:
			GlobalInputMap.dogs[dog][skin].unlocked = true


func _on_lock_hats_pressed() -> void:
	for key in GlobalInputMap.hats:
		if key != "NONE" and key != "TEST":
			GlobalInputMap.hats[key].unlocked = false


func _on_lock_maps_pressed() -> void:
	for key in GlobalInputMap.Maps:
		if key != "FIELD":
			GlobalInputMap.Maps[key].unlocked = false
	var main_menu = get_tree().root.find_child("MainMenu", true,false)
	if not is_instance_valid(main_menu):
		Logging.error("Could not find main menu from debug settings on lock maps!")
		return
	else:
		main_menu.create_level_buttons()


func _on_lock_skins_pressed() -> void:
	for dog in GlobalInputMap.dogs:
		for skin in GlobalInputMap.dogs[dog]:
			if dog != "DEFAULT":
				GlobalInputMap.dogs[dog][skin].unlocked = false
	

func _on_back_pressed() -> void:
	UINavigator.back()
	

func _on_purchase_ad_removal_pressed() -> void:
	if GameSettings.billingManager:
		GameSettings.billingManager.show_ad_removal_popup()
	else:
		Logging.error("Billing manager not found in GameSettings!")


func _on_show_age_screen_pressed() -> void:
	UINavigator.open_from_scene(NEUTRAL_AGE_SCREEN)


func _on_give_treats_pressed() -> void:
	GameSettings.total_treats += 10000


func _on_play_ad_pressed() -> void:
	if GameSettings.adManager and GameSettings.adManager.admob_initialized:
		GameSettings.adManager.admob.show_interstitial_ad()
	else:
		Logging.error("Could not show interstitial ad! Admob is not properly initialized.")
		


func _on_consume_purchase_pressed() -> void:
	GameSettings.billingManager._consume_purchase()


func _on_toggle_banner_pressed() -> void:
	if GameSettings.adManager:
		if GameSettings.adManager.banner_ad_showing:
			GameSettings.adManager.hide_banner_ad()
		else:
			GameSettings.adManager.show_banner_ad()
		
	pass # Replace with function body.
