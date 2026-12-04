extends VBoxContainer
var _changes_made : bool = true
@onready var controls_explanation: Label = $ControlsExplanation
@onready var hold: AudioButton = $HBoxContainer2/Hold
@onready var tap: AudioButton = $HBoxContainer2/Tap


func _ready() -> void:
	hold.set_pressed_no_signal(GlobalInputMap.Player_Controls_Selected[0])
	tap.set_pressed_no_signal(!GlobalInputMap.Player_Controls_Selected[0])
	_update_controls_explanation(GlobalInputMap.Player_Controls_Selected[0])
	

func _on_hold_controls_toggled(toggled_on: bool) -> void:
	GameSettings.setControls(toggled_on)
	_changes_made = true
	_update_controls_explanation(toggled_on)


func _update_controls_explanation(hold_enabled: bool) -> void:
	if hold_enabled:
		controls_explanation.text = tr("HOLD_CONTROLS_EXPLANATION")
	else:
		controls_explanation.text = tr("TAP_CONTROLS_EXPLANATION")
