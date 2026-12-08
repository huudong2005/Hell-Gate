extends AnimatedSprite2D

## Loads and plays the pixelfx wall torch sprite sheet via PixelfxLoader.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")

@export var json_path: String = "res://fx/torch.json"
@export var texture_path: String = "res://fx/torch.png"


func _ready() -> void:
	var spec := _PixelfxLoader.load_into_animated_sprite(self, json_path, texture_path)
	if bool(spec.get("ok", false)):
		play(str(spec.get("anim_name", "torch")))
	else:
		push_warning("WallTorch failed to load pixelfx: %s" % str(spec.get("error", "")))
