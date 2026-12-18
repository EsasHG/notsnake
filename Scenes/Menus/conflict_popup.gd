extends PopupContainer

class_name ConflictPopup

@onready var local_save_container: VBoxContainer = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/LocalSaveContainer
@onready var server_save_container: VBoxContainer = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/ServerSaveContainer

@onready var local_save_title: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/LocalSaveContainer/TitleLabel
@onready var local_save_time: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/LocalSaveContainer/HBoxContainer/VBoxContainer2/TimestampLabel
@onready var local_time_played: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/LocalSaveContainer/HBoxContainer/VBoxContainer2/TimePlayedLabel
@onready var choose_local_button: AudioButton = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/LocalSaveContainer/ChooseButton

@onready var server_save_title: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/ServerSaveContainer/TitleLabel
@onready var server_save_time: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/ServerSaveContainer/HBoxContainer/VBoxContainer2/TimestampLabel
@onready var server_time_played: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/ServerSaveContainer/HBoxContainer/VBoxContainer2/TimePlayedLabel
@onready var choose_server_button: AudioButton = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/HSplitContainer/ServerSaveContainer/ChooseButton

func disable_buttons() -> void:
	choose_local_button.disabled = true
	choose_server_button.disabled = true
