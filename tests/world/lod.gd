extends SceneTree

const Kit = preload("res://world/scenery.gd")
var failed := false

# Dummy rendering does not populate MultiMesh bounds. Compute from the
# transforms submitted to the production batch builder before it clears them.
class Sampler extends "res://world/scenery.gd":
	func emit_batch(id):
		var records = batches[id]
		var first = get_child_count()
		super.emit_batch(id)
		for index in range(first,get_child_count()):
			var g = get_child(index)
			var local = g.multimesh.mesh.get_aabb()
			var bounds = records[0][0]*local
			for record in records:
				bounds = bounds.merge(record[0]*local)
			g.set_meta("bounds",bounds)

func _initialize():
	run.call_deferred()

func require(ok, context):
	if not ok:
		failed = true
		push_error(context)

func run():
	Kit.prepare()
	for key in Kit.PAIRS:
		var near_mesh = Kit.meshes[key]
		var far_mesh = Kit.meshes[Kit.PAIRS[key]]
		require(near_mesh.get_aabb().is_equal_approx(far_mesh.get_aabb()),key+" bounds")
		var high = near_mesh.get_faces().size()/3
		var low = far_mesh.get_faces().size()/3
		require(low<high and high<4000,key+" budget")
		print(key," triangles ",high," / ",low)
	var w = preload("res://world/world_manager.gd").new()
	for cell in [12,18,26]:
		var peak := 0
		var switches := 0
		var max_jump := 0
		var groups := 0
		for id in [8,0]:
			# Use the production tile to include peripheral trees and the sanctuary.
			var tile = load("res://world/region.gd").new()
			tile.scenery.free()
			tile.scenery = Sampler.new()
			var kit = tile.scenery
			set_meta("cedar_cell",cell)
			tile.position = w.center(id)
			root.add_child(tile)
			tile.build(id,w.COLORS[id],w.BOSSES[id])
			while tile.is_baking() or not kit.pending.is_empty():
				await physics_frame
			for level in 4:
				kit.apply_detail(level)
				var near = {}
				for g in kit.get_children():
					var lod = g.get_meta("lod")
					var key = g.get_meta("piece")
					require((g.visibility_range_end_margin==0)==(lod==0),"outer cull margin")
					require(g.visibility_range_begin_margin==0,"paired switch margin")
					if lod==0:
						near[key]=g
					if lod==1:
						var high = near[key]
						require(high.get_meta("bounds").is_equal_approx(g.get_meta("bounds")),"batch bounds")
						require((high.visible and high.visibility_range_end==g.visibility_range_begin) or (not high.visible and g.visibility_range_begin==0),"unpaired LOD")
			kit.apply_detail(2)
			var changes = {}
			for g in kit.get_children():
				if g.get_meta("lod")!=0:
					continue
				groups+=1
				var center = g.get_meta("bounds").get_center()
				var prev := false
				var key = g.get_meta("piece")
				var delta = (Kit.meshes[key].get_faces().size()-Kit.meshes[Kit.PAIRS[key]].get_faces().size())/3
				for step in 173:
					var cam = Vector3(0,1.75,31-.25*step)
					var active = center.distance_to(cam)<g.visibility_range_end
					if step>0 and active!=prev and center.z<cam.z:
						switches+=1
						var n = g.multimesh.instance_count
						peak=maxi(peak,n)
						changes[step]=changes.get(step,0)+delta*n
						max_jump=maxi(max_jump,changes[step])
					prev=active
			tile.free()
		print("CELL ",cell," groups ",groups," switches ",switches," peak instances ",peak," peak triangle swap ",max_jump)
	w.free()
	if not failed:
		print("LOD PASS")
	quit(int(failed))
