extends "res://world/world_manager.gd"

# Keep the host's tile builder and asynchronous first bake. Only visited tiles
# occupy the cache. Parked bodies, nav regions and markers must all leave play.
var parked := {}
var inactive_map := NavigationServer3D.map_create()

func _exit_tree():
	NavigationServer3D.free_rid(inactive_map)
	super()

func _activate(tile, active: bool):
	tile.set_navigation_map(get_world_3d().navigation_map if active else inactive_map)
	tile.enabled = active
	tile.visible = active
	tile.process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
	for point in tile.points:
		var kind = point.get_meta("kind")
		var group = "kage_"+kind
		if not active:
			point.remove_from_group(group)
			continue
		point.add_to_group(group)
		if point.has_meta("home"):
			point.position = point.get_meta("home")
		if kind in ["herb","chest","crystal","berry","timber"]:
			point.visible = kind+str(tile.index) not in journey.data.taken

func stream(p):
	var changed := false
	for id in GRID:
		var d = (center(id)-p).abs()
		if max(d.x,d.z)<72 and not loaded.has(id):
			var tile = parked.get(id)
			if tile:
				parked.erase(id)
				_activate(tile,true)
			else:
				tile = Region.new()
				tile.position = center(id)
				tile.terrain = terrain_material
				tile.pavilion = pavilion
				add_child(tile)
				tile.force_update_transform()
				tile.build(id,COLORS[id],BOSSES[id])
			loaded[id] = tile
			region_loaded.emit(id,tile)
			changed = true
		elif max(d.x,d.z)>82 and loaded.has(id):
			region_unloading.emit(id,loaded[id])
			parked[id] = loaded[id]
			_activate(parked[id],false)
			loaded.erase(id)
			changed = true
	if changed:
		sync_links()
