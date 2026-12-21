class_name PostFX
extends CanvasLayer
## Full-screen retro look (pixelation + posterise + grain + vignette).
## Sits on layer -1: over the 3D scene, under every HUD/menu layer.

const SHADER := preload("res://assets/shaders/post_retro.gdshader")

func _init() -> void:
	layer = -1
	name = "PostFX"

func _ready() -> void:
	var rect := ColorRect.new()
	rect.name = "Screen"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	add_child(rect)
