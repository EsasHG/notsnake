extends HBoxContainer

@onready var label: Label = $Label



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_update_label_text()


func _update_label_text():
	label.text = tr(Difficulty.get_text())
	label.add_theme_color_override("font_color",Difficulty.get_color())
	
func _on_left_arrow_pressed() -> void:
	var i = Difficulty.difficulty as int
	i-=1;
	if i <0:
		i = Difficulty.DIFFICULTY.values().back()
	Difficulty.difficulty = i as Difficulty.DIFFICULTY
	_update_label_text()


func _on_right_arrow_pressed() -> void:
	var i = Difficulty.difficulty as int
	i+=1;
	if i >= Difficulty.DIFFICULTY.values().size():
		i = Difficulty.DIFFICULTY.values().front()
	Difficulty.difficulty = i as Difficulty.DIFFICULTY
	_update_label_text()
