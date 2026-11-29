extends VBoxContainer

@export var day_line_edit: LineEdit
@export var month_line_edit: LineEdit 
@export var year_line_edit: LineEdit 
@onready var error_label: Label = $ErrorLabel
@onready var confirm: Button = $Confirm

var days_in_month :Array[int] = [31,28,31,30,31,30,31,31,30,31,30,31]
var _selected_year:int = -1
var _selected_month:int = -1
var _selected_day:int = -1
var _current_date : Dictionary
var error_color: Color = Color.from_string("cb2d22",Color.PURPLE)

func _ready() -> void:
	_current_date = Time.get_date_dict_from_system()
	error_label.visible = false
	day_line_edit.text_submitted.connect(_day_submitted)
	month_line_edit.text_submitted.connect(_month_submitted)
	year_line_edit.text_submitted.connect(func(_text): confirm.pressed.emit())


func _day_submitted(_text: String) -> void:
	month_line_edit.grab_focus()


func _month_submitted(_text: String) -> void:
	year_line_edit.grab_focus()
	
	
func _is_leap_year(year:int) -> bool:
	return ((year % 4 == 0) && (year % 100 != 0)) || (year % 400 == 0)
	
	
func _check_date_valid() -> bool:
	var res = true
	if _check_day_valid():
		day_line_edit.remove_theme_color_override("font_color")
	else:
		res = false
	if _check_month_valid():
		month_line_edit.remove_theme_color_override("font_color")
	else:
		res = false
	if _check_year_valid():
		year_line_edit.remove_theme_color_override("font_color")
	else:
		res = false
		
	if res:
		error_label.visible = false
	return res


func _check_day_valid() -> bool:
	var max_day: int = days_in_month[_selected_month-1] if _selected_month in range(1,12) else 31
	if _is_leap_year(_selected_year) and _selected_month == 2:
		max_day+=1
	if _selected_year == _current_date.year and _selected_month == _current_date.month:
		max_day = _current_date.day
	if _selected_day < 1 or _selected_day > max_day:
		day_line_edit.add_theme_color_override("font_color",error_color)
		return false
	return true
	

func _check_month_valid() -> bool:
	var max_month:int = 12 if _selected_year != _current_date.year else _current_date.month
	if _selected_month < 1 or _selected_month > max_month:	
		month_line_edit.add_theme_color_override("font_color",error_color)
		return false
	return true


func _check_year_valid() -> bool:
	if 1900 > _selected_year or _selected_year > _current_date.year:
		year_line_edit.add_theme_color_override("font_color",error_color)
		return false
	return true


func _on_confirm_pressed() -> void:
	if !_check_date_valid():
		error_label.visible = true
	else:
		var year = _selected_year
		var month = _selected_month+1
		var day = _selected_day+1
		var age = _current_date.year - year
		if month > _current_date.month:
			age-=1
		elif month == _current_date.month and day > _current_date.day:
			age-=1
		
		var age_group : AdManager.AGE_GROUP
		if age < 13:
			age_group = AdManager.AGE_GROUP.UNDER_13
		elif age < 16:
			age_group = AdManager.AGE_GROUP.UNDER_16
		elif age < 18:
			age_group = AdManager.AGE_GROUP.UNDER_18
		else:
			age_group = AdManager.AGE_GROUP.ADULT
		GameSettings.set_age_group(age_group)
		SaveManager._save_age_group()
		UINavigator.force_back()


func _on_day_line_edit_text_changed(new_text: String) -> void:	
	day_line_edit.remove_theme_color_override("font_color")
	if new_text.is_valid_int() and (new_text.length() == 1 or new_text.length() == 2):
		_selected_day = int(new_text)
		if new_text.length() == 2:
			day_line_edit.text_submitted.emit(new_text)
	else:
		_selected_day = 0


func _on_month_line_edit_text_changed(new_text: String) -> void:
	month_line_edit.remove_theme_color_override("font_color")	
	if new_text.is_valid_int() and (new_text.length() == 1 or new_text.length() == 2):
		_selected_month = int(new_text)
		if new_text.length() == 2:
			month_line_edit.text_submitted.emit(new_text)
	else:
		_selected_month = 0
	
	
func _on_year_line_edit_text_changed(new_text: String) -> void:
	year_line_edit.remove_theme_color_override("font_color")
	if new_text.is_valid_int() and new_text.length() <= 4:
		_selected_year = int(new_text)
	else:
		_selected_year = 0
