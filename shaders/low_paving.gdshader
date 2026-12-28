shader_type spatial;
render_mode vertex_lighting, specular_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
uniform float repeats_per_meter = .18;
varying vec2 ground_uv;
void vertex(){
	ground_uv = (MODEL_MATRIX * vec4(VERTEX,1.)).xz * repeats_per_meter;
}
void fragment(){
	ALBEDO = tint * texture(grain,ground_uv).rgb;
	ROUGHNESS = 1.;
}
