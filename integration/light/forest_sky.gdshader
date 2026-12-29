shader_type sky;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform float azimuth;
uniform float exposure = 0.46;
uniform vec3 mist : source_color;
uniform float night;
uniform vec3 ray;
void sky(){
	// Compress the upper hemisphere while keeping the forest horizon level.
	vec3 d = normalize(EYEDIR * vec3(1.,3.,1.));
	vec2 uv = vec2((atan(d.x,-d.z)-azimuth)/TAU + 629.5/1024.,
		acos(clamp(d.y,-1.,1.))/PI);
	vec3 radiance = textureLod(panorama,uv,AT_CUBEMAP_PASS ? 0. : 1.6).rgb;
	vec3 light = radiance * exposure;
	float peak = max(max(light.r,light.g),light.b);
	light /= 1. + peak * (AT_CUBEMAP_PASS ? .09 : .46);
	float alignment=max(dot(EYEDIR,ray),0.);
	light*=mix(vec3(1.18,1.,.74),vec3(.058,.13,.30),night);
	vec3 disc=mix(vec3(1.,.57,.19),vec3(.38,.64,1.),night);
	vec3 glow=disc*(.48*pow(alignment,32.)+1.45*pow(alignment,360.)+4.*smoothstep(.9995,.9997,alignment));
	COLOR = AT_CUBEMAP_PASS ? light : mix(mist,light,smoothstep(-.06,.34,EYEDIR.y)*.8)+glow*(1.-night*.58);
}
