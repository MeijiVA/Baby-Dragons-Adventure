extends Resource
class_name DialogueResource

@export var speaker := ""
@export_multiline var text := ""
@export var story_flag := &""
@export var quest_id := &""
@export var completes_quest := false
@export var reaction := &""


static func create(
	speaker_name: String,
	message: String,
	flag: StringName = &"",
	quest: StringName = &"",
	complete_quest: bool = false,
	dialogue_reaction: StringName = &""
) -> DialogueResource:
	var dialogue := DialogueResource.new()
	dialogue.speaker = speaker_name
	dialogue.text = message
	dialogue.story_flag = flag
	dialogue.quest_id = quest
	dialogue.completes_quest = complete_quest
	dialogue.reaction = dialogue_reaction
	return dialogue
