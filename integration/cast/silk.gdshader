shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D dye : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D weave : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float rain;
uniform float fury;
uniform vec3 aura : source_color;
void fragment(){
	vec3 col=texture(dye,UV).rgb;
	vec3 data=texture(orm,UV).rgb;
	float zone=floor(UV.x*4.)+4.*floor((1.-UV.y)*4.);
	float skin=1.-step(.5,zone);
	float cloth=(zone==3.||zone==4.||zone==9.||zone==12.||zone==14.) ? 1. : 0.;
	vec2 n=texture(relief,UV).rg*2.-1.;
	n+=texture(weave,UV*3.).rg*cloth*.31-.155*cloth;
	NORMAL_MAP=vec3(.5+.5*n,1.);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	ALBEDO=col*(1.-.16*rain*cloth);
	ROUGHNESS=clamp(data.g-.13*rain,.17,.93);
	METALLIC=data.b;
	RIM=.29+.25*cloth;
	RIM_TINT=.42;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH=skin*.29;
	ANISOTROPY=.36*data.b;
#endif
	EMISSION=col*.045+fury*aura*(zone==12.?1.9:.12);
}
