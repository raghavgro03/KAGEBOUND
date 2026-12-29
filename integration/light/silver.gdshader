shader_type spatial;
render_mode world_vertex_coords,cull_disabled;
uniform vec2 wind_dir=vec2(1.,0.);
uniform float wind=1.;
uniform vec3 walker;
uniform float rush;
varying float shade;
void vertex(){
	vec2 centre=MODEL_MATRIX[3].xz;
	float t=TIME*2.-dot(centre,wind_dir)*.62;
	float gust=.22+.19*sin(t)+.07*sin(t*2.4+VERTEX.y);
	vec2 away=centre-walker.xz;
	float bend=1.-smoothstep(.1,1.28+.57*rush,length(away));
	vec2 wave=wind_dir*wind*gust+away/max(.07,length(away))*bend*.77;
	VERTEX.xz+=wave*UV.y*UV.y;
	VERTEX.y-=(.4*bend+.11*length(wave))*UV.y;
	NORMAL=normalize(vec3(-wave.x,1.,-wave.y));
	shade=.72+.22*cos(centre.y*4.+centre.x*11.);
}
void fragment(){
	float plume=smoothstep(.26,.68,COLOR.b);
	ALBEDO=mix(vec3(.27,.31,.087)*(.35+UV.y),vec3(.94,.82,.61),plume)*shade;
	ROUGHNESS=.83;
	BACKLIGHT=vec3(.7,.59,.36)*(.4+.6*plume);
	EMISSION=ALBEDO*.12;
}
