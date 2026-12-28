shader_type sky;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform float azimuth;
uniform float exposure = 0.46;
uniform vec3 mist : source_color;
void sky(){
	// Compress the upper hemisphere while keeping the forest horizon level.
	vec3 d = normalize(EYEDIR * vec3(1.,3.,1.));
	vec2 uv = vec2((atan(d.x,-d.z)-azimuth)/TAU + 629.5/1024.,
		acos(clamp(d.y,-1.,1.))/PI);
	vec3 radiance = textureLod(panorama,uv,AT_CUBEMAP_PASS ? 0. : 1.6).rgb;
	vec3 light = radiance * exposure;
	float peak = max(max(light.r,light.g),light.b);
	light /= 1. + peak * (AT_CUBEMAP_PASS ? .09 : .46);
	COLOR = AT_CUBEMAP_PASS ? light : mix(mist,light,smoothstep(-.06,.34,EYEDIR.y)*.8);
}
