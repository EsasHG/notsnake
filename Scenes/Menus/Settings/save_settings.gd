extends VBoxContainer
@onready var enable_cloud: AudioButton = $EnableCloud
@onready var disable_cloud: AudioButton = $DisableCloud
@onready var ad_layout_container: AdLayout = $"../../../.."
@onready var settings_screen: VBoxContainer = $"../SettingsScreen"

const POPUP_MENU = preload("uid://chupiwnqy5234")
const BUTTON_POPUP = preload("uid://70kwshshla4q")
var _changes_made:bool = false
@onready var description_label: Label = $DescriptionLabel
@onready var sync_label: Label = $SyncLabel

func _ready() -> void:
	_update_visuals()


func _process(delta: float) -> void:
	var time_text = tr("NEVER")
	var last_sync = max(SaveManager.last_cloud_load,SaveManager.last_cloud_save)
	if last_sync > 0:
		var seconds_since_sync = floori((Time.get_ticks_msec() - last_sync)/1000.0)
		var minutes_since_sync = floori(seconds_since_sync/60)
		seconds_since_sync = floori(seconds_since_sync)%60
		time_text = str(minutes_since_sync) + "m " + str(seconds_since_sync) + "s"
		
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
	if GameSettings.userAuthenticated:
		enable_cloud.disabled = true
		SaveManager.cloud_save_enabled = true
		SaveManager.game_saved.connect(_on_game_saved)
		if SaveManager.snapshotClient:
			SaveManager.snapshotClient.snapshots_loaded.connect(_on_snapshots_loaded)
		SaveManager._load_from_cloud()
	else:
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
	GameSettings.signInClient.sign_in()
	GameSettings.signInClient.user_authenticated.connect(_signin_result)
	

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
	SaveManager.cloud_settings_saved.connect(_on_cloud_settings_saved)
	SaveManager.disable_cloud_saves()


func _on_cloud_settings_saved(success:bool):
	UINavigator.back()
	var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)
	if success:
		popup.title.text = tr("CLOUD_SAVE_DISABLED")
		popup.description.text = tr("CLOUD_SAVE_DISABLED_DESCRIPTION")
	elif success:
		popup.title.text = tr("CLOUD_SAVE_DISABLE_FAILED")
		popup.description.text = tr("SAVE_CREATE_UNKNOWN_ERROR_DESCRIPTION")
	_update_visuals()
	SaveManager.cloud_settings_saved.disconnect(_on_cloud_settings_saved)


func _on_snapshots_loaded(snapshots: Array[PlayGamesSnapshotMetadata]) -> void:
	SaveManager.snapshotClient.snapshots_loaded.disconnect(_on_snapshots_loaded)
	if snapshots.size() == 0:
		SaveManager.create_cloud_save()
	else:
		UINavigator.back()
		var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)	
		popup.title.text = tr("SAVE_CREATED")
		popup.description.text = tr("SAVE_CREATED_DESCRIPTION")
		_update_visuals()
		
	
func _on_game_saved(success:bool, to_cloud:bool) -> void:
	UINavigator.back()
	var popup:PopupContainer = UINavigator.open_from_scene(POPUP_MENU, true,false, settings_screen._on_saves_pressed)
	if not to_cloud:
		popup.title.text = tr("SAVE_CREATE_ERROR")
		popup.description.text = tr("SAVE_CREATE_UNKNOWN_ERROR_DESCRIPTION")
	elif success:
		popup.title.text = tr("SAVE_CREATED")
		popup.description.text = tr("SAVE_CREATED_DESCRIPTION")
	_update_visuals()
	SaveManager.game_saved.disconnect(_on_game_saved)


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
