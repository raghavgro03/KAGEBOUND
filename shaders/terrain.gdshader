shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 stone : source_color = vec3(.33,.30,.29);
uniform vec3 moss : source_color = vec3(.33,.43,.17);
uniform float wetness : hint_range(0,1);
varying vec3 pos;
varying vec3 normal;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 w=pow(abs(normalize(normal)),vec3(4.));
	w/=dot(w,vec3(1.));
	vec3 p=pos*.21;
	float a=dot(w,vec3(texture(grain,p.yz).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	float b=texture(grain,p.xz*7.).r;
	float growth=smoothstep(.8,1.45,normal.y+a*.9+b*.25);
	ALBEDO=mix(stone,moss,growth)*(.32+a*b*2.5)*(1.-.42*wetness);
	ROUGHNESS=clamp(.65+.35*b-.51*wetness,.14,1.);
	NORMAL=normalize(NORMAL+.17*vec3(dFdx(b),dFdy(b),0.));
}
