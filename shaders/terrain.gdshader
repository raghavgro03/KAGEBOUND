shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D base_map : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool mapped = false;
uniform float tile_m : hint_range(.25,16.) = 2.;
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
	vec3 n=normalize(normal);
	vec3 w=pow(abs(n),vec3(4.));
	w/=dot(w,vec3(1.));
	vec3 p=pos/tile_m;
	float a=dot(w,vec3(texture(grain,p.yz).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	float macro_noise=texture(grain,pos.xz/32.).r;
	float near_weight=1.-smoothstep(6.,30.,length(VERTEX));
	float b=mix(.5,texture(grain,p.xz*4.).r,near_weight);
	float growth=smoothstep(.93,1.55,n.y+a*.46+macro_noise*.5);
	vec3 pigment=mix(stone,moss,growth)*(.68+.57*a+.32*(b-.5));
	float rough=.78+.23*(b-.5);
	AO=.75+.25*a;
	if(mapped){
		vec3 packed=texture(orm,p.xz).rgb;
		pigment=mix(pigment,texture(base_map,p.xz).rgb,w.y);
		rough=mix(rough,packed.g,w.y);
		AO=mix(AO,packed.r,w.y);
		METALLIC=packed.b*w.y;
		vec2 bump=texture(normal_map,p.xz).rg*2.-1.;
		n=normalize(n+vec3(bump.x,0.,bump.y)*w.y*near_weight);
	}
	// Screen derivatives reconstruct the local height gradient on sloped ground.
	vec3 dx=dFdx(pos),dy=dFdy(pos);
	vec3 u=cross(dy,n),v=cross(n,dx);
	float det=dot(dx,u);
	float height=(a*.013+b*.002)*near_weight;
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(abs(det),.0000001);
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n-slope));
	ALBEDO=pigment*(.64+.7*macro_noise)*(1.-.36*wetness);
	ROUGHNESS=clamp(rough-.48*wetness,.15,1.);
}
