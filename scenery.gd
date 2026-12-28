extends RefCounted
# Sky, terrain, foliage, grass, ridges and weather.

static var cache={}

static func sky():
 var shader=Shader.new()
 shader.code="""
shader_type sky;
uniform vec3 tint : source_color = vec3(.55,.45,.62);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,s=0.0;for(int i=0;i<5;i++){s+=a*noise(p);p*=2.03;a*=.5;}return s;}
void sky(){
 vec3 d=EYEDIR;
 float h=clamp(d.y,0.0,1.0);
 vec3 c=mix(vec3(1.0,.56,.27),mix(tint,vec3(.11,.19,.38),.55),pow(h,.42));
 float sun=max(dot(d,LIGHT0_DIRECTION),0.0);
 c+=vec3(1.0,.55,.22)*pow(sun,6.0)*.55+vec3(1.0,.78,.45)*pow(sun,60.0)*.8;
 c+=vec3(18.0,11.0,5.0)*smoothstep(.99955,.9998,sun);
 float cloud=smoothstep(.48,.78,fbm(d.xz/(d.y+.16)*1.7+vec2(TIME*.006,0.0)))*smoothstep(0.02,.2,d.y);
 c=mix(c,mix(vec3(.5,.3,.36),vec3(1.0,.72,.48),pow(sun,3.0)),cloud*.8);
 if(d.y<0.0)c=mix(vec3(1.0,.56,.27)*.55,vec3(.13,.11,.09),clamp(-d.y*5.0,0.0,1.0));
 COLOR=c;
}
"""
 var m=ShaderMaterial.new()
 m.shader=shader
 var s=Sky.new()
 s.sky_material=m
 s.radiance_size=Sky.RADIANCE_SIZE_128
 return s

static func environment(tint):
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=sky()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_sky_contribution=1.0
 env.ambient_light_energy=1.0
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.92
 env.tonemap_white=6.0
 env.fog_enabled=true
 env.fog_density=.011
 env.fog_sky_affect=.12
 env.fog_sun_scatter=.25
 env.glow_enabled=true
 env.glow_intensity=.55
 env.glow_strength=.9
 env.glow_bloom=.04
 env.glow_hdr_threshold=1.1
 env.ssao_radius=.7
 env.ssao_intensity=2.2
 env.adjustment_enabled=true
 env.adjustment_contrast=1.09
 env.adjustment_saturation=1.06
 recolor(env,tint)
 return env

static func recolor(env,tint):
 env.fog_light_color=Color("d99a78").lerp(Color(tint),.34)
 env.sky.sky_material.set_shader_parameter("tint",Color(tint).lerp(Color("8b7aa0"),.45))

static func surface(color,freq,rough,bump=3.0,scale=.25):
 var key=[color,freq,rough,bump,scale]
 if not cache.has(key):
  var m=StandardMaterial3D.new()
  var n=FastNoiseLite.new()
  n.frequency=freq
  n.fractal_octaves=5
  var ramp=Gradient.new()
  ramp.set_color(0,Color(color).darkened(.34))
  ramp.set_color(1,Color(color).lightened(.14))
  var tex=NoiseTexture2D.new()
  tex.noise=n
  tex.seamless=true
  tex.color_ramp=ramp
  var normal=NoiseTexture2D.new()
  normal.noise=n
  normal.seamless=true
  normal.as_normal_map=true
  normal.bump_strength=bump
  m.albedo_texture=tex
  m.normal_enabled=true
  m.normal_texture=normal
  m.roughness=rough
  m.uv1_triplanar=true
  m.uv1_world_triplanar=true
  m.uv1_scale=Vector3.ONE*scale
  cache[key]=m
 return cache[key]

# Height is zero across the whole playable road so movement is unchanged.
static func height(noise,x,z):
 var edge=clampf((absf(x)-11.0)/22.0,0.0,1.0)
 return edge*edge*(noise.get_noise_2d(x,z)*11.0+7.0)

static func terrain(region,tint):
 var noise=FastNoiseLite.new()
 noise.seed=7
 noise.frequency=.035
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(0)
 var offset=-41.76*region
 var xs=36
 var zs=16
 for i in xs:
  for j in zs:
   for v in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
    var x=-72.0+144.0*(i+v[0])/xs
    var z=-30.68+41.76*(j+v[1])/zs
    st.add_vertex(Vector3(x,height(noise,x,z+offset)-.02,z))
 st.index()
 st.generate_normals()
 var mesh=MeshInstance3D.new()
 mesh.mesh=st.commit()
 mesh.material_override=surface(Color("646a3c").lerp(Color(tint),.12).to_html(false),.02,.97,4.0,.09)
 return mesh

static func ridge(seed_value,radius_z,base,color,z):
 var noise=FastNoiseLite.new()
 noise.seed=seed_value
 noise.frequency=.018
 noise.fractal_octaves=5
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var profile=[]
 for i in 101:
  var x=-150.0+i*3.0
  profile.append(Vector3(x,base+noise.get_noise_1d(x)*base*1.1+minf(absf(x)*.09,9),0))
 for i in 100:
  var a: Vector3=profile[i]
  var b: Vector3=profile[i+1]
  for v in [Vector3(a.x,-3,radius_z),a,b,Vector3(a.x,-3,radius_z),b,Vector3(b.x,-3,radius_z)]: st.add_vertex(v)
 st.generate_normals()
 var mesh=MeshInstance3D.new()
 mesh.mesh=st.commit()
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=1.0
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override=m
 mesh.position.z=z
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return mesh

static func wind_material():
 if not cache.has("wind"):
  var shader=Shader.new()
  shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float sway = .16;
varying vec3 pigment;
void vertex(){
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 float gust=sin(TIME*1.7+w.x*.45+w.z*.3)+.5*sin(TIME*3.3+w.x*1.3-w.z*.8);
 VERTEX.x+=gust*sway*UV.y*UV.y;
 VERTEX.z+=gust*sway*.4*UV.y*UV.y;
 pigment=COLOR.rgb;
 NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
 ALBEDO=pigment*mix(.55,1.15,UV.y);
 ROUGHNESS=1.0;
 BACKLIGHT=pigment*.35;
}
"""
  var m=ShaderMaterial.new()
  m.shader=shader
  cache["wind"]=m
 return cache["wind"]

static func blades(st,origin,h,w,angle,bend,color):
 var side=Vector3(cos(angle),0,sin(angle))*w
 var lean=Vector3(-sin(angle),0,cos(angle))*bend
 var points=[]
 for i in 4:
  var u=i/3.0
  var mid=origin+Vector3.UP*h*u+lean*u*u
  points.append([mid-side*(1-u*.92),mid+side*(1-u*.92),u])
 for i in 3:
  var a=points[i]
  var b=points[i+1]
  for v in [[a[0],a[2]],[a[1],a[2]],[b[1],b[2]],[a[0],a[2]],[b[1],b[2]],[b[0],b[2]]]:
   st.set_color(Color(color))
   st.set_uv(Vector2(0,v[1]))
   st.add_vertex(v[0])

static func tuft(kind):
 var key="tuft"+str(kind)
 if not cache.has(key):
  var rng=RandomNumberGenerator.new()
  rng.seed=11+kind
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 16:
   var tall=.62 if kind==1 else .34
   blades(st,Vector3(rng.randf_range(-.3,.3),0,rng.randf_range(-.3,.3)),rng.randf_range(tall*.55,tall),.014,rng.randf()*TAU,rng.randf_range(.04,.2),["75803a","939046","b49a50","5d6e34"][rng.randi()%4])
  var mesh=st.commit()
  mesh.surface_set_material(0,wind_material())
  cache[key]=mesh
 return cache[key]

static func grass(region,count):
 var rng=RandomNumberGenerator.new()
 rng.seed=101+region
 var holder=Node3D.new()
 for kind in 2:
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.mesh=tuft(kind)
  data.instance_count=count if kind==0 else count/3
  for i in data.instance_count:
   var side=-1 if rng.randf()<.5 else 1
   var x=side*(rng.randf_range(4.7,13.0) if kind==0 else rng.randf_range(5.4,11.0))
   var b=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.75,1.3))
   data.set_instance_transform(i,Transform3D(b,Vector3(x,0,rng.randf_range(-30.6,11.0))))
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=data
  inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  inst.visibility_range_end=90
  holder.add_child(inst)
 return holder

# A clump of small leaf cards used to build tree canopies.
static func canopy(color):
 var key="canopy"+color
 if not cache.has(key):
  var rng=RandomNumberGenerator.new()
  rng.seed=5
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 520:
   var p=Vector3(rng.randfn(),rng.randfn()*.65,rng.randfn()).limit_length(2.2)*.22
   var a=Vector3(rng.randf_range(-1,1),rng.randf_range(-.5,.5),rng.randf_range(-1,1)).normalized()*.048
   var b=a.cross(Vector3.UP).normalized()*.032
   var shade=Color(color).darkened(rng.randf_range(0,.3))
   for v in [[p-a,0.2],[p+b,0.6],[p+a,1.0],[p-a,0.2],[p+a,1.0],[p-b,0.6]]:
    st.set_color(shade)
    st.set_uv(Vector2(0,v[1]))
    st.add_vertex(v[0])
  var mesh=st.commit()
  mesh.surface_set_material(0,wind_material())
  cache[key]=mesh
 return cache[key]

static func trunk():
 if not cache.has("trunk"):
  var mesh=CylinderMesh.new()
  mesh.top_radius=.28
  mesh.bottom_radius=.5
  mesh.height=1.0
  mesh.radial_segments=10
  cache["trunk"]=mesh
 return cache["trunk"]

static func leaf_mesh(color):
 var quad=QuadMesh.new()
 quad.size=Vector2(.09,.055)
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.roughness=.9
 quad.material=m
 return quad

static func leaves():
 var p=CPUParticles3D.new()
 p.amount=170
 p.lifetime=9.0
 p.preprocess=9.0
 p.mesh=leaf_mesh("e58a4c")
 p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 p.emission_box_extents=Vector3(9,.6,16)
 p.direction=Vector3(1,-.4,.2)
 p.spread=35
 p.initial_velocity_min=.3
 p.initial_velocity_max=1.1
 p.gravity=Vector3(.12,-.42,0)
 p.angular_velocity_min=-220
 p.angular_velocity_max=220
 p.particle_flag_rotate_y=true
 p.angle_min=0
 p.angle_max=360
 return p

static func sparks(color):
 var p=CPUParticles3D.new()
 p.one_shot=true
 p.explosiveness=1.0
 p.amount=36
 p.lifetime=.38
 var mesh=QuadMesh.new()
 mesh.size=Vector2(.012,.11)
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_color=Color(color)*4.0
 m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 m.billboard_keep_scale=true
 mesh.material=m
 p.mesh=mesh
 p.particle_flag_align_y=true
 p.direction=Vector3.UP
 p.spread=110
 p.initial_velocity_min=2.0
 p.initial_velocity_max=6.5
 p.gravity=Vector3(0,-12,0)
 p.scale_amount_min=.5
 p.scale_amount_max=1.4
 return p
