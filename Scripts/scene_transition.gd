extends Control

class_name  SceneTransition
@onready var panel: Panel = $Panel
@onready var start_x: float = panel.position.x
@onready var dog_control: Control = $Panel/AdLayoutContainer/Control

@export var skip_transition_in:bool = false
var transitionTime: float = 0.1

signal transition_in_finished
signal transition_out_finished


func _ready() -> void:
	Logging.logMessage("Scene transition ready")
	if skip_transition_in:
		Logging.logMessage("Skipping transition in!")
		panel.position = Vector2(0,0)
		panel.modulate.a = 1
	else:
		transition_in()
	
	
func transition_in() -> void:
	Logging.logMessage("transitioning in!")
	
	panel.position = Vector2(0,0)
	panel.modulate.a = 0
	var tween:Tween = get_tree().create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "modulate:a", 1, transitionTime)
	tween.tween_callback(_transition_in_finished)


func _transition_in_finished():
	transition_in_finished.emit()


func transition_out() -> void:
	Logging.logMessage("transitioning out!")
	var tween:Tween = get_tree().create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 0, transitionTime) 
	tween.tween_callback(_transition_out_finished)


func _transition_out_finished() -> void:
	transition_out_finished.emit()
	queue_free()
