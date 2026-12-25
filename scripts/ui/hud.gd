extends CanvasLayer
## Tâm ngắm và lời nhắc tương tác.

@onready var _prompt: Label = $Prompt


func _on_player_prompt_changed(text: String) -> void:
	_prompt.text = "[E] " + text if text else ""
