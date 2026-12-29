shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
uniform vec3 root : source_color = vec3(.055,.13,.066);
uniform vec3 tip : source_color = vec3(.62,.67,.27);
uniform float wind = 1.;
uniform vec3 walker;
uniform float rush;
uniform vec2 wind_dir = vec2(1.,0.);
varying float shade;
void vertex(){
	vec2 p=MODEL_MATRIX[3].xz;
	float t=TIME*1.6-dot(p,wind_dir)*.48;
	float bend=wind*(.038+.065*sin(t)+.022*sin(2.3*t+VERTEX.y))*UV.y;
	VERTEX.xz+=wind_dir*bend*UV.y;
	vec2 away=p-walker.xz;
	VERTEX.xz+=away/max(length(away),.04)*(1.-smoothstep(.08,1.+rush*.6,length(away)))*UV.y*.38;
	NORMAL=normalize(mix(NORMAL,vec3(0.,1.,0.),.32)+vec3(wind_dir.x,.0,wind_dir.y)*bend*2.);
	shade=.88+.12*sin(p.x*23.+p.y);
}
void fragment(){
	// Back faces use the same upward field normal to avoid alternating black blades.
	ALBEDO=mix(root,tip,UV.y)*shade;
	ROUGHNESS=.84;
	EMISSION=ALBEDO*.052;
}
