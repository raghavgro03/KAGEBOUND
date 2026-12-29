extends RefCounted
## Build and cache hard-surface parts in metre space. Each finished part is one draw.
static var cache := {}
static var surface: StandardMaterial3D
var st := SurfaceTool.new()

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not surface:
		surface = StandardMaterial3D.new()
		surface.vertex_color_use_as_albedo = true
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.roughness = .76
	st.set_material(surface)

func triangle(a:Vector3,b:Vector3,c:Vector3,dye):
	var normal = (c-a).cross(b-a)
	if normal.length_squared()<.0000000001: return
	st.set_normal(normal.normalized())
	st.set_color(dye if dye is Color else Color(dye))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func quad(a,b,c,d,dye):
	triangle(a,b,c,dye)
	triangle(a,c,d,dye)

func box(p:Vector3,size:Vector3,dye):
	var x=Vector3.RIGHT*size.x*.5
	var y=Vector3.UP*size.y*.5
	var z=Vector3.BACK*size.z*.5
	for s in [-1,1]:
		var a=p+s*x
		quad(a-y-z*s,a-y+z*s,a+y+z*s,a+y-z*s,dye)
		a=p+s*y
		quad(a-x-z*s,a+x-z*s,a+x+z*s,a-x+z*s,dye)
		a=p+s*z
		quad(a-y-x*s,a+y-x*s,a+y+x*s,a-y+x*s,dye)

func stem(a:Vector3,b:Vector3,r:float,tip:float,dye,n:=7):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.UP if abs(axis.y)<.95 else Vector3.FORWARD).normalized()
	var v=axis.cross(u)
	var prev=u
	for i in range(1,n+1):
		var angle=TAU*i/n
		var d=u*cos(angle)+v*sin(angle)
		quad(a+prev*r,b+prev*tip,b+d*tip,a+d*r,dye)
		triangle(a,a+prev*r,a+d*r,dye)
		triangle(b,b+d*tip,b+prev*tip,dye)
		prev=d

func oval(p:Vector3,r:Vector3,dye,n:=10,rings:=6):
	var prev=[]
	for j in rings+1:
		var lat=PI*(float(j)/rings-.5)
		var row=[]
		for i in n:
			var phi=i*TAU/n
			row.append(p+r*Vector3(cos(phi)*cos(lat),sin(lat),sin(phi)*cos(lat)))
		if j:
			for i in n:
				quad(prev[i-1],prev[i],row[i],row[i-1],dye)
		prev=row

func finish(key):
	st.index()
	cache[key]=st.commit()

static func put(parent:Node,key:String,pos:=Vector3.ZERO,yaw:=0.,limit:=45.) -> MeshInstance3D:
	var item=MeshInstance3D.new()
	item.mesh=cache[key]
	item.name=key
	item.position=pos
	item.rotation.y=yaw
	item.visibility_range_end=limit
	item.visibility_range_end_margin=2.
	parent.add_child(item)
	return item
