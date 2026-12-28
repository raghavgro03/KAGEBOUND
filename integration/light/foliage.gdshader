shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
uniform vec3 root : source_color = vec3(.055,.13,.066);
uniform vec3 tip : source_color = vec3(.72,.72,.25);
uniform float wind = 1.;
uniform vec2 wind_dir = vec2(1.,0.);
varying float shade;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float t=TIME*1.9-dot(p.xz,wind_dir)*.9;
	VERTEX.xz+=wind_dir*wind*(sin(t)+.45*sin(t*2.2))*.1*UV.y*UV.y;
	shade=.82+.18*sin(p.x*23.+p.z);
}
void fragment(){
	ALBEDO=mix(root,tip,UV.y)*shade;
	ROUGHNESS=.82;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	EMISSION=ALBEDO*.12;
}
