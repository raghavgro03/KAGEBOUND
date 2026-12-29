extends SkeletonModifier3D

# Sample collision only on physics ticks. Never write to the combat skeleton's rest pose.
var body: CharacterBody3D
var feet: Array[int] = []
var offsets := [0.,0.]
var slopes := [Vector3.UP,Vector3.UP]

func _ready():
	var rig = get_skeleton()
	body = rig.find_parent("CharacterBody3D*") as CharacterBody3D
	var node:Node=rig
	while node and not body:
		if node is CharacterBody3D: body=node
		node=node.get_parent()
	if not body:
		active=false
		set_physics_process(false)
		return
	feet=[rig.find_bone("Foot.L"),rig.find_bone("Foot.R")]

func _physics_process(dt):
	var rig=get_skeleton()
	if not rig or not body: return
	for i in 2:
		var shoe = rig.global_transform * rig.get_bone_global_pose(feet[i]).origin
		var ray=PhysicsRayQueryParameters3D.create(shoe+Vector3.UP*.23,shoe-Vector3.UP*.35)
		ray.exclude=[body.get_rid()]
		var hit=body.get_world_3d().direct_space_state.intersect_ray(ray)
		var lift=0.
		var up=Vector3.UP
		if hit and hit.normal.y>.72 and shoe.y-body.global_position.y<.22:
			lift=clampf(hit.position.y-body.global_position.y,-.11,.13)
			up=hit.normal
		offsets[i]=lerpf(offsets[i],lift,1-exp(-22*dt))
		slopes[i]=slopes[i].lerp(up,1-exp(-22*dt)).normalized()

func _process_modification():
	var rig=get_skeleton()
	if not rig: return
	for i in feet.size():
		var pose=rig.get_bone_global_pose(feet[i])
		pose.origin.y+=offsets[i]
		pose.basis=Basis(Quaternion(Vector3.UP,rig.global_basis.inverse()*slopes[i]))*pose.basis
		rig.set_bone_global_pose(feet[i],pose)
