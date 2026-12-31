class_name PlayerPane
extends Control
## One player's screen region: SubViewportContainer → SubViewport (camera rig) + HUD overlay
## (ARCHITECTURE §4). [DreadPostFx] draws the per-pane Dread shader on the container.

@onready var container: SubViewportContainer = %SubViewportContainer
@onready var sub_viewport: SubViewport = %SubViewport
@onready var camera: PlayerCamera = %PlayerCamera
@onready var hud: PlayerHUD = %PlayerHUD


func _ready() -> void:
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The world inside must pause with the game even though the UI around it doesn't.
	sub_viewport.process_mode = Node.PROCESS_MODE_PAUSABLE
	var post_fx: DreadPostFx = DreadPostFx.new()
	post_fx.container = container
	post_fx.camera = camera
	add_child(post_fx)
	apply_render_settings()
	Settings.setting_changed.connect(_on_setting_changed)


## Shows/hides the pane. Hidden panes stop rendering (SubViewportContainer disables the
## SubViewport) and must also stop acting as a 3D audio listener.
func set_active(active: bool) -> void:
	visible = active
	sub_viewport.audio_listener_enable_3d = active
	camera.set_process(active)


func apply_layout(layout: SplitLayout.Layout) -> void:
	camera.apply_layout(layout)


## SubViewports don't inherit the project's AA/scaling settings, so apply them explicitly.
func apply_render_settings() -> void:
	sub_viewport.msaa_3d = Settings.get_value(&"msaa_3d")
	var render_scale: float = Settings.get_value(&"render_scale")
	sub_viewport.scaling_3d_scale = render_scale
	sub_viewport.scaling_3d_mode = (
			Viewport.SCALING_3D_MODE_FSR if render_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == &"msaa_3d" or key == &"render_scale":
		apply_render_settings()
