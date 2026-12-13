extends AdLayout

class_name PopupContainer
@onready var title: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/TitleLabel
@onready var description: Label = $OuterPanelContainer/ScrollContainer/InnerContainer/VBoxContainer/DescriptionLabel
@onready var close_button: AudioButton = $OuterPanelContainer/CloseButton

func hide_back_button() -> void:
	close_button.visible = false
