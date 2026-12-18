extends VBoxContainer
@onready var enable_cloud: AudioButton = $EnableCloud
@onready var delete_saves: AudioButton = $"Delete saves"
@onready var disable_cloud: AudioButton = $DisableCloud

@onready var ad_layout_container: AdLayout = $"../../../.."
@onready var settings_screen: VBoxContainer = $"../SettingsScreen"

const POPUP_MENU = preload("uid://chupiwnqy5234")
const BUTTON_POPUP = preload("uid://70kwshshla4q")
const CLOUD_SAVE_FOUND = preload("uid://bov0um0nhmvve")

var _changes_made:bool = false
@onready var description_label: Label = $DescriptionLabel
@onready var sync_label: Label = $SyncLabel

func _ready() -> void:
	_update_visuals()


func _process(_delta: float) -> void:
	var time_text = tr("NEVER")
	var last_sync = max(SaveManager.last_cloud_load,SaveManager.last_cloud_save)
	if last_sync > 0:
		time_text = SaveManager.ms_to_string(Time.get_ticks_msec() - last_sync)
	sync_label.text = tr("LAST_CLOUD_SYNC") + " " + time_text


func _update_visuals() -> void:
	if OS.has_feature("mobile"):
		enable_cloud.visible = !SaveManager.cloud_save_enabled
		description_label.visible = !SaveManager.cloud_save_enabled
		disable_cloud.visible = SaveManager.cloud_save_enabled
		sync_label.visible = SaveManager.cloud_save_enabled
	else:
		enable_cloud.visible = false
		disable_cloud.visible = false
		description_label.visible = false
		sync_label.visible = SaveManager.cloud_save_enabled
		
		
func _on_enable_cloud_pressed() -> void:
	if !GameSettings.userAuthenticated:
		_show_sign_in_popup()
	else:
		enable_cloud.disabled = true
		delete_saves.disabled = true
		SaveManager.cloud_save_enabled = true
		if SaveManager.snapshotClient:
			SaveManager._load_snapshots()
			UINavigator._back_allowed = false
			var snapshots = await SaveManager.snapshotClient.snapshots_loaded
			if snapshots.size() == 0:
				SaveManager.create_cloud_save()
				UINavigator._back_allowed = true
				UINavigator.back()
				var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)	
				popup.title.text = tr("SAVE_CREATED")
				popup.description.text = tr("SAVE_CREATED_DESCRIPTION")
				_update_visuals()
			else:
				var snapshotMetadata :PlayGamesSnapshotMetadata = SaveManager._check_snapshots(snapshots)
				if snapshotMetadata == null:
					UINavigator._back_allowed = true
					UINavigator.back()
					var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)	
					popup.title.text = tr("SAVE_CREATE_ERROR")
					popup.description.text = tr("UNKNOWN_ERROR")
				else:
					SaveManager.snapshotClient.load_game(snapshotMetadata.unique_name)
					var snapshot: PlayGamesSnapshot = await SaveManager.snapshotClient.game_loaded
					if snapshot == null:
						UINavigator._back_allowed = true
						UINavigator.back()
						var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)	
						popup.title.text = tr("SAVE_LOAD_ERROR")
						popup.description.text = tr("UNKNOWN_ERROR")
					else:
						UINavigator._back_allowed = true
						UINavigator.back()
						var popup:ConflictPopup = UINavigator.open_from_scene(CLOUD_SAVE_FOUND, true,true, settings_screen._on_saves_pressed)
						popup.title.text = tr("CLOUD_SAVE_FOUND")
						popup.description.text = tr("OVERWRITE_LOCAL_QUESTION")
						popup.local_save_title.text = tr("LOCAL")
						var unlocks : Dictionary = SaveManager._get_unlocks_save_content()
						var unlocked_maps : int = unlocks["unlocked_maps"].size()
						var unlocked_hats : int = unlocks["unlocked_hats"].size()
						var unlocked_skins : int = unlocks["unlocked_skins"].size()
						popup.local_save_container.get_child(1).get_child(1).get_child(2).text = str(unlocked_maps)
						popup.local_save_container.get_child(1).get_child(1).get_child(3).text = str(unlocked_skins)
						popup.local_save_container.get_child(1).get_child(1).get_child(4).text = str(unlocked_hats)
						popup.server_save_title.text = tr("CLOUD")
						var cloud_save : Dictionary = bytes_to_var(snapshot.content)
						unlocks = cloud_save["unlocks"]
						unlocked_maps = unlocks["unlocked_maps"].size()
						unlocked_hats = unlocks["unlocked_hats"].size()
						unlocked_skins = unlocks["unlocked_skins"].size()
						popup.server_save_container.get_child(1).get_child(1).get_child(2).text = str(unlocked_maps)
						popup.server_save_container.get_child(1).get_child(1).get_child(3).text = str(unlocked_skins)
						popup.server_save_container.get_child(1).get_child(1).get_child(4).text = str(unlocked_hats)
						popup.choose_local_button.pressed.connect(_on_local_save_selected)
						popup.choose_server_button.pressed.connect(_on_cloud_save_selected.bind(cloud_save))
						popup.choose_server_button.pressed.connect(popup.disable_buttons)
						popup.choose_local_button.pressed.connect(popup.disable_buttons)
			UINavigator._back_allowed = true
			enable_cloud.disabled = false
			delete_saves.disabled = false


func _show_sign_in_popup() -> void:
	if GameSettings.signInClient:
		#Also requires binding this control's back to open save settings again...
		#this is a pretty bad workaround to stop adlayoutcontainer from appearing behind the new screen. 
		UINavigator.back()
		var popup:ButtonPopup = UINavigator.open_from_scene(BUTTON_POPUP,true,false,settings_screen._on_saves_pressed)
		popup.title.text = tr("CLOUD_SIGN_IN")
		popup.description.text = tr("CLOUD_SIGN_IN_DESCRIPTION")
		popup.left_button.text = tr("YES")
		popup.left_button.pressed.connect(try_signin)
		popup.right_button.text = tr("NO")
		popup.right_button.pressed.connect(UINavigator.back)
			

func try_signin() -> void:
	Logging.logMessage("trying signin from save manager")
	GameSettings.signInClient.user_authenticated.connect(_signin_result,CONNECT_ONE_SHOT)
	GameSettings.signInClient.sign_in()
	

func _signin_result(is_authenticated:bool) -> void:
	var popup:ButtonPopup = UINavigator.open_from_scene(BUTTON_POPUP,true,false,settings_screen._on_saves_pressed)
	popup.title.text = tr("CLOUD_SIGN_IN")
	popup.right_button.text = tr("BACK")
	popup.right_button.pressed.connect(UINavigator.back)
	popup.left_button.visible = false
	popup.right_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	if is_authenticated:
		popup.description.text = tr("CLOUD_SIGN_IN_SUCCESS")
	else:
		popup.description.text = tr("CLOUD_SIGN_IN_FAILED")
		
	
func _on_disable_cloud_pressed() -> void:
	SaveManager.cloud_settings_saved.connect(_on_cloud_disabled,CONNECT_ONE_SHOT)
	SaveManager.disable_cloud_saves()


func _on_cloud_disabled(success:bool):
	if SaveManager.cloud_save_enabled:
		return
	UINavigator.back()
	var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)
	if success:
		popup.title.text = tr("CLOUD_SAVE_DISABLED")
		popup.description.text = tr("CLOUD_SAVE_DISABLED_DESCRIPTION")
		delete_saves.disabled = false
		enable_cloud.disabled = false
	else:
		popup.title.text = tr("CLOUD_SAVE_DISABLE_FAILED")
		popup.description.text = tr("UNKNOWN_ERROR")
	_update_visuals()
	

func _on_local_save_selected() -> void:
	SaveManager.save_game()
	var save_result = await SaveManager.game_saved
	UINavigator.force_back()
	_on_game_saved(save_result[0],save_result[1])
	SaveManager._save_cloud_settings()
	


func _on_cloud_save_selected(cloud_save:Dictionary) -> void:
	SaveManager.set_save_content(cloud_save)
	UINavigator.force_back()
	UINavigator.back()
	var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)
	popup.title.text = tr("CLOUD_SAVE_LOADED")
	popup.description.visible = false
	_update_visuals()
	SaveManager._save_cloud_settings()
	
	
func _on_game_saved(success:bool, to_cloud:bool) -> void:
	UINavigator.back()
	var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)
	if not to_cloud:
		popup.title.text = tr("SAVE_CREATE_ERROR")
		popup.description.text = tr("UNKNOWN_ERROR")
	elif success:
		popup.title.text = tr("SAVE_CREATED")
		popup.description.text = tr("SAVE_CREATED_DESCRIPTION")
	_update_visuals()


func _on_delete_saves_pressed() -> void:
	UINavigator.back()
	var popup:ButtonPopup = UINavigator.open_from_scene(BUTTON_POPUP,true,false,settings_screen._on_saves_pressed)
	popup.title.text = tr("CONFIRM_SAVE_DELETE")
	popup.description.text = tr("CONFIRM_SAVE_DELETE_DESCRIPTION")
	popup.left_button.text = tr("CONFIRM_SAVE_DELETE_BUTTON")
	popup.left_button.theme_type_variation = "DangerButton"
	popup.left_button.pressed.connect(_on_delete_saves_confirmed)
	popup.right_button.text = tr("BACK")
	popup.right_button.pressed.connect(UINavigator.back)


func _on_delete_saves_confirmed() -> void:
	SaveManager.saves_deleted.connect(_on_saves_deleted, CONNECT_ONE_SHOT)
	SaveManager._delete_saves()
	
	
func _on_saves_deleted(success:bool) -> void:
	if success: 
		var popup:ButtonPopup = UINavigator.open_from_scene(BUTTON_POPUP,true,true,settings_screen._on_saves_pressed)
		popup.title.text = tr("SAVES_DELETED")
		popup.description.text = tr("RESTART_GAME_DESCRIPTION")
		popup.left_button.text = tr("QUIT")
		popup.left_button.theme_type_variation = "DangerButton"
		popup.left_button.pressed.connect(get_tree().quit)
		popup.right_button.visible = false
		popup.hide_back_button()
	else: 
		var popup:ButtonPopup = UINavigator.open_from_scene(BUTTON_POPUP,true,false,settings_screen._on_saves_pressed)
		popup.title.text = tr("UNKNOWN_ERROR")
		popup.description.text = tr("SAVE_DELETE_ERROR")
		popup.left_button.text = tr("RETRY")
		popup.left_button.theme_type_variation = "DangerButton"
		popup.left_button.pressed.connect(_on_delete_saves_confirmed)
		popup.right_button.text = tr("BACK")
		popup.right_button.pressed.connect(UINavigator.back)
	

func _submenu_back() -> void:
	ad_layout_container.visible = true
