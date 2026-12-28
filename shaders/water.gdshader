shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(.04,.27,.29);
uniform vec3 haze : source_color = vec3(.87,.64,.53);
uniform float wind = 1.;
uniform vec2 wind_dir = vec2(1.,0.);
varying vec2 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y+=wind*.043*(sin(dot(p,wind_dir)*1.4-TIME)+sin(dot(p,vec2(-wind_dir.y,wind_dir.x)*1.8+wind_dir)-TIME*1.3));
}
void fragment(){
	vec2 uv=p*vec2(.095,.29);
	vec2 n=vec2(texture(grain,uv-wind_dir*TIME*.036).r,texture(grain,uv.yx-wind_dir.yx*TIME*.055).r)-.5;
	vec3 wave=normalize(vec3(n*wind*.54,1.));
	NORMAL=normalize(TANGENT*wave.x+BINORMAL*wave.y+NORMAL*wave.z);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=mix(deep,haze,f);
	EMISSION=haze*f*.25;
	ROUGHNESS=.13;
	SPECULAR=.88;
}
