shader_type sky;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform float azimuth;
uniform float exposure = 0.46;
uniform vec3 mist : source_color;
uniform float night;
uniform vec3 ray;
float hash(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float sky_noise(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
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
	vec2 p=EYEDIR.xz/(max(.04,EYEDIR.y)+.14)*vec2(1.8,3.3);
	float cloud=sky_noise(p)*.53+sky_noise(2.2*p)*.27+sky_noise(4.7*p)*.14+sky_noise(11.1*p)*.06;
	vec3 sky=mix(mist*1.25,mix(vec3(.19,.42,.69),vec3(.005,.019,.085),night),smoothstep(-.04,.64,EYEDIR.y));
	sky=mix(sky,mix(vec3(1.42,1.13,.85),vec3(.089,.14,.21),night),smoothstep(.46,.73,cloud)*.8);
	COLOR=AT_CUBEMAP_PASS ? light : sky+glow*(1.-night*.58);
}
