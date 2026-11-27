extends RefCounted

## Small, transient responses for optional animal greetings. Quest instructions
## and task completion rules remain owned by the game state and main scene.
const AMBIENT_REPEAT_COOLDOWN := 2.5

static func ambient_response(animal_id: String, state) -> String:
	if state == null:
		return ""
	match animal_id:
		"rabbit":
			if not state.is_q012_complete():
				return ""
			if state.is_q012_complete():
				return "兔子：谢谢你和大家一起建设小岛！去四处看看吧。"
			if state.is_q005_complete():
				return "兔子：花园恢复生机啦，慢慢把小岛布置成喜欢的样子吧。"
			if state.is_q004_complete():
				return "兔子：狐狸已经住进新家了，小岛越来越热闹。"
			return "兔子：小桥修好啦，可以去右边继续探索。"
		"fox":
			if not state.is_q004_complete():
				return ""
			if state.is_q009_complete():
				return "狐狸：鸟屋也有新朋友啦，小岛真热闹！"
			return "狐狸：新家真舒服，谢谢你帮我安顿下来！"
		"turtle":
			if not state.is_q005_complete():
				return ""
			if state.is_q006_complete():
				return "乌龟：花园布置得真漂亮，谢谢你！"
			return "乌龟：谢谢你把池塘和花园照料得这么好！"
		"bird":
			if not state.is_q009_complete():
				return ""
			if state.is_q010_complete():
				return "小鸟：新家很温暖，谢谢你常来看我们！"
			return "小鸟：谢谢你帮我建好鸟屋！"
	return ""
