shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
void fragment(){
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec3 reflected=texture(mirror,uv).rgb;
	vec2 slab=abs(fract(UV*vec2(31.,16.))-.5);
	float seam=smoothstep(.486,.5,max(slab.x,slab.y));
	float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float depth=smoothstep(0.,.32,UV.y);
	vec3 tint=mix(vec3(.12,.065,.115),vec3(.085,.11,.17),depth);
	ALBEDO=mix(tint,reflected*(vec3(.81,.84,.90)),.74+.25*fresnel)-.018*seam;
}
