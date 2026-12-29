extends RefCounted

# Hips are authored at the mesh landmark. Keep the mouth fixed relative to
# that rest frame, even when the instance has the testing host's PI correction.
const MOUTH := Vector3(-.249,1.032,-.090)
const TANGENT := Vector3(-.102,-.32,.812)

static func scabbard_world(rig: Skeleton3D, height_m:=1.8) -> Transform3D:
	var hips := rig.find_bone("Hips")
	var rest := rig.get_bone_global_rest(hips)
	var mouth := Transform3D(Basis.looking_at(TANGENT.normalized(),Vector3.UP),MOUTH+Vector3.UP*(height_m-1.8)*.77745)
	return rig.global_transform * rig.get_bone_global_pose(hips) * rest.affine_inverse() * mouth
