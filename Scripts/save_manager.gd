extends Node

@onready var snapshotClient : PlayGamesSnapshotsClient = get_tree().root.find_child("PlayGamesSnapshotsClient", true, false)

signal _files_loaded(success:bool)
signal game_saved(success:bool,to_cloud:bool)
signal age_group_saved(success:bool)
signal cloud_settings_saved(success:bool)
signal saves_deleted(success:bool)

var loaded_snapshot: PlayGamesSnapshot = null

const LOCAL_SAVE_FILE = "user://cloud_save.save"
const CLOUD_SETTINGS_FILE = "user://cloud_settings.save"
const AGE_GROUP_FILE = "user://age_group.save"

const CONFLICT_POPUP = preload("uid://chylx0i6w8on4")
const POPUP_MENU = preload("uid://chupiwnqy5234")

var cloud_save_enabled = true
var last_cloud_save = 0
var last_cloud_load = 0

var _conflict : PlayGamesSnapshotConflict = null
var _force_cloudsave_reload : bool = true

var _things_unlocked : int
var _time_started : float
var _save_file_name : String = "Save_1"
var _save_file_description : String = "Save 1"
var _loaded_time_played : int = 0


func _init() -> void:
	_load_cloud_settings()


func _ready() -> void:
	#GameSettings.signInClient.user_authenticated.connect(_on_user_authenticated)
	if snapshotClient:
		#snapshotClient.snapshots_loaded.connect(_on_snapshots_loaded)
		#snapshotClient.game_loaded.connect(_on_snapshot_loaded)
		snapshotClient.game_saved.connect(_on_game_saved)
		snapshotClient.conflict_emitted.connect(_on_conflict)
		
	_time_started = Time.get_unix_time_from_system()
	_load_age_group()
	 

func _save_cloud_settings() -> void:
	var saveJson : Dictionary = {
		"cloud_save_enabled" = cloud_save_enabled,
		"save_file" = _save_file_name,
		"save_description" = _save_file_description,
	}
	var save_bytes = var_to_bytes(saveJson)
	var save_file = FileAccess.open(CLOUD_SETTINGS_FILE, FileAccess.WRITE)
	var saved: bool = save_file.store_buffer(save_bytes)
	if !saved:
		Logging.logMessage("Error saving cloud settings: " + error_string(save_file.get_error()))
	cloud_settings_saved.emit(saved)


func _load_cloud_settings() -> void:
	var save_file = FileAccess.open(CLOUD_SETTINGS_FILE, FileAccess.READ)
	if save_file == null:
		Logging.error("Could not open file: " + CLOUD_SETTINGS_FILE + ". Error: " + error_string(FileAccess.get_open_error()))
		cloud_save_enabled = false
		_save_cloud_settings()
	else:
		var buffer = save_file.get_buffer(save_file.get_length())
		var node_data : Dictionary = bytes_to_var(buffer)
		cloud_save_enabled = node_data["cloud_save_enabled"]
		_save_file_name = node_data["save_file"]
		_save_file_description = node_data["save_description"]


func _save_age_group() -> void:
	var saveJson : Dictionary = {
		"age_group" = GameSettings.age_group
	}
	var save_bytes = var_to_bytes(saveJson)
	var save_file = FileAccess.open(AGE_GROUP_FILE, FileAccess.WRITE)
	var saved: bool = save_file.store_buffer(save_bytes)
	if !saved:
		Logging.logMessage("Error saving age group: " + error_string(save_file.get_error()))
	age_group_saved.emit(saved)
	

func _load_age_group() -> bool:
	var save_file = FileAccess.open(AGE_GROUP_FILE, FileAccess.READ)
	if save_file == null:
		Logging.error("Error opening file " + AGE_GROUP_FILE + ": " + error_string(FileAccess.get_open_error()))
		return false
	else:
		var buffer = save_file.get_buffer(save_file.get_length())
		var node_data : Dictionary = bytes_to_var(buffer)
		GameSettings.set_age_group(node_data["age_group"])
		return true


func create_cloud_save() -> void:
	cloud_save_enabled = true
	_save_cloud_settings()
	save_game()


func disable_cloud_saves() -> void:
	cloud_save_enabled = false
	_save_cloud_settings()
	

func show_cloud_saves() -> void:
	if GameSettings.userAuthenticated:
		Logging.logMessage("Showing cloud saves!")
		snapshotClient.show_saved_games("Saves",false,true,3)
	else:
		var popup = UINavigator.open_from_scene(POPUP_MENU)
		popup.title.text = tr("ERROR")
		popup.description.text = tr("CLOUD_SAVES_UNAVALIABLE")


func load_game() -> bool:
	var success: bool = false
	if cloud_save_enabled and snapshotClient:
		_load_snapshots()
		var snapshots = await snapshotClient.snapshots_loaded
		var snapshotMetadata : PlayGamesSnapshotMetadata = _check_snapshots(snapshots)
		if snapshotMetadata != null:
			snapshotClient.load_game(snapshotMetadata.unique_name)
			var snapshot = await snapshotClient.game_loaded
			if snapshot != null:
				loaded_snapshot = snapshot
				_save_file_name = snapshot.metadata.unique_name
				_save_file_description = snapshot.metadata.description
				_loaded_time_played = snapshot.metadata.played_time
				set_save_content(bytes_to_var(snapshot.content))
				success = true
				_files_loaded.emit(true)
	if !success:
		success = _load_from_local()
	return success
		
func set_save_content(save: Dictionary) -> void:
	_set_settings_save_content(save["settings"])
	_set_score_save_content(save["scores"])
	_set_unlocks_save_content(save["unlocks"])
		

func save_game() -> void:
	if cloud_save_enabled:
		_save_to_cloud()
	else:
		_save_to_local()


func _delete_saves() -> void:
	Logging.logMessage("Deleting saves!")
	if cloud_save_enabled:
		snapshotClient.delete_snapshot(_save_file_name)
	var error = DirAccess.remove_absolute(LOCAL_SAVE_FILE)
	if error != Error.OK:
		Logging.error("Error deleting local save file! Error: " + error_string(error))
		saves_deleted.emit(false)
		return
	error = DirAccess.remove_absolute(CLOUD_SETTINGS_FILE)
	if error != Error.OK:
		Logging.error("Error deleting local save file! Error: " + error_string(error))
		saves_deleted.emit(false)
		return
	error = DirAccess.remove_absolute(AGE_GROUP_FILE)
	if error != Error.OK:
		Logging.error("Error deleting local save file! Error: " + error_string(error))
		saves_deleted.emit(false)
		return
		
	saves_deleted.emit(true)


func _load_snapshots() -> void:
	snapshotClient.load_snapshots(_force_cloudsave_reload)
	_force_cloudsave_reload = false
	last_cloud_load = Time.get_ticks_msec()
	
	
func _load_from_local() -> bool: 
	var save: Dictionary = _load_local_file()
	if not save.is_empty():
		_set_settings_save_content(save["settings"])
		if save.has("scores"):
			_set_score_save_content(save["scores"])
		elif save.has("highScores"):
			_set_score_save_content(save["highScores"])
		_set_unlocks_save_content(save["unlocks"])
		_files_loaded.emit(true)
		return true
	else:
		_files_loaded.emit(false)
		return true
		

func _load_local_file() -> Dictionary:
	Logging.logMessage("Looking for locally saved file.")
	var save_file = FileAccess.open(LOCAL_SAVE_FILE, FileAccess.READ)
	if save_file == null:
		Logging.error("Error opening file '" + LOCAL_SAVE_FILE + "' " + error_string(FileAccess.get_open_error()))
		return {}
	else:
		var buffer = save_file.get_buffer(save_file.get_length())
		var node_data : Dictionary = bytes_to_var(buffer)
		return node_data
		

func _get_settings_save_content() -> Dictionary:
	var settings = {
		"musicVol" = GameSettings.musicVol, 
		"sfxVol" = GameSettings.sfxVol, 
		"musicMuted" = GameSettings.musicMuted, 
		"sfxMuted" = GameSettings.sfxMuted, 
		"controls" = GlobalInputMap.Player_Controls_Selected[0],
		"language" = GameSettings.language,
		"dog" = GlobalInputMap.dogs_selected[0],
		"dogSkin" = GlobalInputMap.skins_selected[0],
		"hat" = GlobalInputMap.hats_selected[0],
		"times_crashed" = GameSettings.times_crashed,
		"skip_intro" = GameSettings.skip_intro,
		"total_treats" = GameSettings.total_treats,
		} 
	return settings


func _set_settings_save_content(node_data: Dictionary) -> void: 
	if node_data.has("sfxVol"):
		GameSettings.setSFXVol(node_data["sfxVol"])
	else:
		Logging.error("Could not load SFX volume from save file!")
		GameSettings.setSFXVol(0.8)
		
	if node_data.has("musicVol"):
		GameSettings.setMusicVol(node_data["musicVol"])
	else:
		Logging.error("Could not load music volume from save file!")
		GameSettings.setMusicVol(0.8)
		
	if node_data.has("sfxMuted"):
		GameSettings.setSFXMuted(node_data["sfxMuted"])
	else:
		Logging.error("Could not load SFX muted from save file!")
		GameSettings.setSFXMuted(false)
		
	if node_data.has("musicMuted"):
		GameSettings.setMusicMuted(node_data["musicMuted"])
	else:
		Logging.error("Could not load music muted from save file!")
		GameSettings.setMusicMuted(false)
	if node_data.has("controls"):
		GameSettings.setControls(node_data["controls"])
	else:
		GameSettings.setControls(true)
	if node_data.has("language"):
		GameSettings.language = node_data["language"]
		TranslationServer.set_locale(GameSettings.language)
		
	if node_data.has("dog"):
		if not GlobalInputMap.dogs.has(node_data["dog"]):
			Logging.error("Invalid dog found in save file: " + node_data["dog"])
			GlobalInputMap.dogs_selected[0] = "DEFAULT"
		else:
			GlobalInputMap.dogs_selected[0] = node_data["dog"]
	if node_data.has("dogSkin"):
		##Fixing save backwards compatibility
		if node_data["dogSkin"] == "BASSET":
			GlobalInputMap.dogs_selected[0] = "BASSET"
			GlobalInputMap.skins_selected[0] = "BASSET"
			GameSettings.on_dogSkinChanged.emit("BASSET","BASSET")
		elif not GlobalInputMap.dogs[GlobalInputMap.dogs_selected[0]].has(node_data["dogSkin"]):
			Logging.error("Invalid skin found in save file for dog " + GlobalInputMap.dogs_selected[0] + ": " + node_data["dogSkin"])
			GlobalInputMap.dogs_selected[0] = "DEFAULT"
			GlobalInputMap.skins_selected[0] = "DEFAULT"
			GameSettings.on_dogSkinChanged.emit(GlobalInputMap.dogs_selected[0],"DEFAULT")
		else:
			GlobalInputMap.skins_selected[0] = node_data["dogSkin"]
			GameSettings.on_dogSkinChanged.emit(GlobalInputMap.dogs_selected[0],node_data["dogSkin"])
		
	if node_data.has("hat"):
		GlobalInputMap.hats_selected[0] = node_data["hat"]
		GameSettings.on_dogHatChanged.emit(node_data["hat"])
	else:
		GlobalInputMap.hats_selected[0] = "NONE"
	if node_data.has("times_crashed"):
		GameSettings.times_crashed = node_data["times_crashed"]
	if node_data.has("skip_intro"):
		GameSettings.skip_intro = node_data["skip_intro"]
	if node_data.has("total_treats"):
		GameSettings.total_treats = node_data["total_treats"]
		

func _get_score_save_content() -> Dictionary:
	var scores:Dictionary
	for map_name in GlobalInputMap.Maps:
		scores[map_name] = GlobalInputMap.Maps[map_name].high_scores
	return scores
	

func _set_score_save_content(node_data: Dictionary) -> void:
	node_data["FIELD"] = 10
	for map_name in node_data:
		if GlobalInputMap.Maps.has(map_name):
			if node_data[map_name] is Dictionary:
				GlobalInputMap.Maps[map_name].high_scores = node_data[map_name]
			else:
				if GlobalInputMap.Maps[map_name].high_scores[Difficulty.DIFFICULTY.NORMAL] < node_data[map_name]:
					GlobalInputMap.Maps[map_name].high_scores[Difficulty.DIFFICULTY.NORMAL] = node_data[map_name]

func _get_unlocks_save_content() -> Dictionary:
	##Find unlocked maps
	var unlocked_maps :Array[String]
	for map: String in GlobalInputMap.Maps:
		if GlobalInputMap.Maps[map].unlocked:
			unlocked_maps.append(map)
				
	##Find unlocked hats:
	var unlocked_hats : Array[String]
	for hat: String in GlobalInputMap.hats:
		if GlobalInputMap.hats[hat].unlocked:
			unlocked_hats.append(hat)
			
	##Find unlocked skins:
	var unlocked_skins : Array[String]
	for dog_id: String in GlobalInputMap.dogs:
		for skin_id: String in GlobalInputMap.dogs[dog_id]:
			if GlobalInputMap.dogs[dog_id][skin_id].unlocked:
				unlocked_skins.append(dog_id + "/" + skin_id)
	var unlocks = {
			"unlocked_maps" = unlocked_maps,
			"unlocked_hats" = unlocked_hats,
			"unlocked_skins" = unlocked_skins,
			} 
	_things_unlocked = unlocked_maps.size() + unlocked_hats.size()
	return unlocks


func _set_unlocks_save_content(node_data: Dictionary) -> void:
	if node_data.has("unlocked_maps"):
		var unlocked_maps : Array = node_data["unlocked_maps"]
		for map in GlobalInputMap.Maps:
			if unlocked_maps.has(map):
				GlobalInputMap.Maps[map].unlocked = true
			else:
				GlobalInputMap.Maps[map].unlocked = false
				
		#for map in unlocked_maps:
			#if GlobalInputMap.Maps.has(map):
				#GlobalInputMap.Maps[map].unlocked = true
	
	
	if node_data.has("unlocked_hats"):
		var unlocked_hats : Array = node_data["unlocked_hats"]
		for hat in GlobalInputMap.hats:
			if unlocked_hats.has(hat):
				GlobalInputMap.hats[hat].unlocked = true
			else:
				GlobalInputMap.hats[hat].unlocked = false

		#for hat in unlocked_hats:
			#GlobalInputMap.hats[hat].unlocked = true


	if node_data.has("unlocked_skins"):
		var unlocked_skins:Array = node_data["unlocked_skins"]
		for dog in GlobalInputMap.dogs:
			if unlocked_skins.has(dog):
				GlobalInputMap.dogs[dog][GlobalInputMap.dogs[dog].keys().front()].unlocked = true
			else:
				for skin in GlobalInputMap.dogs[dog]:
					var combined = dog + "/" +skin
					if unlocked_skins.has(combined):
						GlobalInputMap.dogs[dog][skin].unlocked = true
					else:
						GlobalInputMap.dogs[dog][skin].unlocked = false
						
		#for skin:String in unlocked_skins:
			#var dog_id = skin.get_slice("/",0)
			#var skin_id = skin.get_slice("/",1)
			#if GlobalInputMap.dogs.has(dog_id):
				#if GlobalInputMap.dogs[dog_id].has(skin_id):
					#GlobalInputMap.dogs[dog_id][skin_id].unlocked = true
				#else:
					#Logging.warn("Invalid skin found in save: " + skin_id + " for dog " + dog_id)
			#else:
				#Logging.warn("Invalid dog found in save: " + dog_id)


func _create_save_content() -> PackedByteArray:
	var settings = _get_settings_save_content()
	var scores = _get_score_save_content()
	var unlocks = _get_unlocks_save_content()
	var save : Dictionary = {
		"settings":settings,
		"scores": scores,
		"unlocks" : unlocks,
	}
	return var_to_bytes(save)
	

func _check_snapshots(snapshots: Array[PlayGamesSnapshotMetadata]) -> PlayGamesSnapshotMetadata:
	match snapshots.size():
		0:
			Logging.logMessage("No snapshots found! Disabling cloud saves.")
			cloud_save_enabled = false
			_save_cloud_settings()
			#_load_from_local()
			return null
		1: 
			_save_file_name = snapshots.back().unique_name
			_save_file_description = snapshots.back().description
			return snapshots.back()
			#snapshotClient.load_game(_save_file_name)
		_:
			Logging.error("Multiple snapshots found! Deleting unexpected snapshots... " + _save_file_name)
			var snapshot_to_load : PlayGamesSnapshotMetadata = null
			for s in snapshots:
				if s.unique_name != _save_file_name:
					Logging.warn("Deleting snapshot " + s.unique_name + ". ID: " + s.snapshot_id)
					snapshotClient.delete_snapshot(s.snapshot_id)
				else:
					snapshot_to_load = s
			return snapshot_to_load


#func _on_snapshot_loaded(snapshot: PlayGamesSnapshot) -> void:
	#var save : Dictionary
	#if snapshot == null:
		#Logging.warn("Cloud snapshot not found! Looking for locally saved file.")
		#_load_from_local()
	#else:
		#_save_file_name = snapshot.metadata.unique_name
		#_save_file_description = snapshot.metadata.description
		#_loaded_time_played = snapshot.metadata.played_time
		#save = bytes_to_var(snapshot.content)
		#_set_settings_save_content(save["settings"])
		#_set_score_save_content(save["scores"])
		#_set_unlocks_save_content(save["unlocks"])
		#_files_loaded.emit(true)
	

func _save_to_cloud() -> bool:
	var save_bytes:PackedByteArray  = _create_save_content()
	
	# Saving file locally first.
	var save_file = FileAccess.open(LOCAL_SAVE_FILE, FileAccess.WRITE)
	save_file.store_buffer(save_bytes)
	var saved_local: bool = save_file.store_buffer(save_bytes)
	if !saved_local:
		Logging.logMessage("Error saving age group: " + error_string(save_file.get_error()))
		game_saved.emit(false,false)
		return false # Don't try saving to cloud if we can't save locally
		
	if GameSettings.userAuthenticated and is_instance_valid(snapshotClient):
		var time_msec : int = Time.get_ticks_msec()
		last_cloud_save = time_msec
		var unix_time = Time.get_unix_time_from_system()
		var total_time_played = time_msec+_loaded_time_played
		Logging.logMessage("Seconds played total (get_ticks_msec): " + str(time_msec/1000.0))
		Logging.logMessage("Seconds played (unix time cache): " + str(unix_time-_time_started))
		snapshotClient.save_game(_save_file_name, _save_file_description, save_bytes, time_msec+total_time_played,_things_unlocked)
		
		return true
	else:
		Logging.error("snapshotClient is unavaliable!")
		game_saved.emit(true,false)
		return false
		

func _on_game_saved(is_saved: bool, save_data_name: String, save_data_description: String) -> void:
	Logging.logMessage("Game saved emitted!")
	if is_saved:
		Logging.logMessage("Game saved to file " + save_data_name + " with description " + save_data_description)
		game_saved.emit(true, true)
	else:
		Logging.error("Game not saved! Saving file locally")
		game_saved.emit(true, false) #already saved locally before trying cloud save.
		

func _save_to_local() -> void:
	var save_bytes:PackedByteArray  = _create_save_content()
	var save_file = FileAccess.open(LOCAL_SAVE_FILE, FileAccess.WRITE)
	var saved: bool = save_file.store_buffer(save_bytes)
	if !saved:
		Logging.logMessage("Error saving save file: " + error_string(save_file.get_error()))
	game_saved.emit(saved,false)

	
func _on_conflict(conflict: PlayGamesSnapshotConflict) -> void:
	Logging.error("Cloud save conflict!")
	_conflict = conflict
	var popup: ConflictPopup  = UINavigator.open_from_scene(CONFLICT_POPUP)
	popup.local_save_title.text =  conflict.conflicting_snapshot.metadata.description
	var local_modified_time = Time.get_datetime_dict_from_unix_time(conflict.conflicting_snapshot.metadata.last_modified_timestamp)
	popup.local_save_time.text = Time.get_datetime_string_from_datetime_dict(local_modified_time,true)
	var time_played = conflict.conflicting_snapshot.metadata.played_time
	popup.local_time_played.text = ms_to_string(time_played)
	popup.choose_local_button.pressed.connect(_local_save_chosen)
	
	popup.server_save_title.text =  conflict.server_snapshot.metadata.description
	var server_modified_time = Time.get_datetime_dict_from_unix_time(conflict.server_snapshot.metadata.last_modified_timestamp)
	popup.server_save_time.text = Time.get_datetime_string_from_datetime_dict(server_modified_time,true)
	time_played = conflict.server_snapshot.metadata.played_time
	popup.server_time_played.text = ms_to_string(time_played)
	popup.choose_server_button.pressed.connect(_server_save_chosen)
	
	 
	
func _local_save_chosen() -> void:
	Logging.logMessage("User chose to keep local save file!")
	if _conflict == null:
		Logging.error("Trying to resolve conflict with local save, but _conflict is null!")
	else:
		snapshotClient.delete_snapshot(_conflict.server_snapshot.metadata.snapshot_id)		
		var snapshot_to_save : PlayGamesSnapshot 
		if _conflict.origin == "SAVE":
			snapshot_to_save = _conflict.server_snapshot
		else: 
			snapshot_to_save = _conflict.conflicting_snapshot
		snapshotClient.save_game(snapshot_to_save.metadata.unique_name, snapshot_to_save.metadata.description,snapshot_to_save.content)
	

func _server_save_chosen() -> void:
	Logging.logMessage("User chose to keep server save file!")	
	if _conflict == null:
		Logging.error("Trying to resolve conflict with server save, but _conflict is null!")
	else:
		snapshotClient.delete_snapshot(_conflict.conflicting_snapshot.metadata.snapshot_id)
		var snapshot_to_save : PlayGamesSnapshot 
		if _conflict.origin == "SAVE":
			snapshot_to_save = _conflict.server_snapshot
		else: 
			snapshot_to_save = _conflict.conflicting_snapshot
		snapshotClient.save_game(snapshot_to_save.metadata.unique_name, snapshot_to_save.metadata.description,snapshot_to_save.content)


func ms_to_string(ms:int) -> String:
	var time_string = ""
	var seconds = floori(ms/1000.0)
	var minutes = floori(seconds/60)
	seconds = floori(seconds)%60
	var hours = floori(minutes/60)
	minutes = floori(minutes)%60
	if hours > 0:
		time_string = str(hours) + "h "
	time_string += str(minutes) + "m " + str(seconds) + "s"
	return time_string
	
