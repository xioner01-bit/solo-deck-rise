extends RefCounted
class_name RewardController


func format_reward_text(reward_id: String, reward_data: Dictionary) -> String:
	return "%s\n%s\n%s" % [
		reward_data.get("title", reward_id),
		reward_data.get("subtitle", reward_data.get("rarity", "Награда")),
		reward_data.get("description", "")
	]
