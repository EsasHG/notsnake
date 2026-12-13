extends RefCounted

class_name Difficulty

enum DIFFICULTY {VERY_EASY, EASY, NORMAL, HARD, INSANE}

static var difficulty : DIFFICULTY = DIFFICULTY.NORMAL

static var difficulty_colors : Dictionary = {
	DIFFICULTY.VERY_EASY: Color.DEEP_SKY_BLUE,
	DIFFICULTY.EASY: Color.SKY_BLUE,
	DIFFICULTY.NORMAL: Color.WHITE,
	DIFFICULTY.HARD: Color("ff756b"), 
	DIFFICULTY.INSANE: Color.ORANGE_RED,
}

static var player_speed : Dictionary={ 
	DIFFICULTY.VERY_EASY: 0.5,
	DIFFICULTY.EASY: 0.7,
	DIFFICULTY.NORMAL: 0.9,
	DIFFICULTY.HARD: 1.1,
	DIFFICULTY.INSANE: 1.5,
}
static var player_segment_spawn_times : Dictionary = {
	DIFFICULTY.VERY_EASY: 0.02,
	DIFFICULTY.EASY: 0.02,
	DIFFICULTY.NORMAL: 0.02,
	DIFFICULTY.HARD: 0.019,
	DIFFICULTY.INSANE: 0.015,
}

static var segments_per_section : Dictionary = {
	DIFFICULTY.VERY_EASY: 23,
	DIFFICULTY.EASY: 20,
	DIFFICULTY.NORMAL: 20,
	DIFFICULTY.HARD: 25,
	DIFFICULTY.INSANE: 45,
}
static func get_text() -> String:
	return Difficulty.DIFFICULTY.keys()[Difficulty.difficulty]


static func get_color() -> Color: 
	return difficulty_colors[difficulty]


static func get_player_speed(): 
	return player_speed[difficulty]
	
	
static func get_player_segment_spawn_time(): 
	return player_segment_spawn_times[difficulty]


static func get_player_segments_per_section(): 
	return segments_per_section[difficulty]
