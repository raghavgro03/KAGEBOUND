extends "res://graphics/render_profile.gd"
## Drop-in profile for the combined host. The base manager owns the only sky and key.
func _init() -> void:
	var canopy := tree_material(Color.WHITE)
	canopy.set_shader_parameter("instance_tint", true)
	surfaces["canopy"] = canopy

func set_quality(level: int) -> void:
	super(level)
	if is_inside_tree():
		get_tree().set_meta("cedar_detail",quality)
		get_tree().call_group("cedar_quality","apply_detail",quality)

func focus(distance_m: float, enabled: bool) -> void:
	# Journey owns fight. The legacy road is continuously combat-capable.
	var host := get_parent()
	set_combat_active(not host.has_method("start_duel") or host.get("fight") != null)
	set_focus(distance_m, enabled)
