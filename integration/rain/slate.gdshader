shader_type spatial;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform float wet;
uniform float rain;
uniform bool detailed;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=world.xz/3.48;
	vec3 data=texture(surface,uv).rgb;
	float mask=texture(surface,uv*.357).b;
	float puddle=smoothstep(.54,.79,wet*(mask+.42*data.b+.24));
	vec3 color=texture(stone,uv).rgb;
	ALBEDO=color*(.72+.49*mask)*(1.-wet*.36-puddle*.22);
	AO=data.r;
	ROUGHNESS=clamp(mix(data.g-.29*wet,.095,puddle),.07,1.);
	SPECULAR=.36+wet*.31;
	vec2 slope=texture(relief,uv).rg*2.-1.;
	slope*=mix(.73,.065,puddle);
	if(detailed && rain>.01 && length(VERTEX)<16.){
		// One local time per cell keeps the wavefronts out of phase.
		vec2 p=world.xz*2.35;
		vec2 cell=floor(p);
		vec2 seed=fract(vec2(dot(cell,vec2(.273,.843)),dot(cell,vec2(.753,.156))));
		vec2 q=fract(p)-.3-.4*seed;
		float r=length(q);
		float t=fract(TIME*1.85+seed.x*7.+seed.y);
		float d=r-t*.32;
		float ring=sin(d*99.)*exp(-abs(d)*32.)*(1.-t);
		slope+=q/max(r,.001)*ring*rain*(.07+.16*puddle);
	}
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
}
