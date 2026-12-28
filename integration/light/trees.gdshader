shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
uniform sampler2D leaves : source_color, hint_default_white, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.25,.37,.16);
uniform vec2 wind_dir = vec2(1.,0.);
uniform float wind = 1.;
uniform float sway_m = .19;
uniform bool instance_tint = false;
void vertex(){
	vec2 center=MODEL_MATRIX[3].xz;
	float phase=TIME*1.6-dot(center,wind_dir)*.48;
	float gust=.25+sin(phase)+.32*sin(phase*2.3+VERTEX.y);
	float flutter=sin(6.*TIME+dot(VERTEX.xz,vec2(2.,4.)));
	VERTEX.xz+=wind_dir*wind*sway_m*(gust+.15*flutter)*(instance_tint ? 1. : COLOR.r*COLOR.r);
}
void fragment(){
	vec4 tex=texture(leaves,UV);
	ALBEDO=tex.rgb*tint*(instance_tint ? COLOR.rgb : vec3(1.));
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.45;
	ROUGHNESS=.78;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
