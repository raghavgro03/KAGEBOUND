shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment(){
	ALBEDO=vec3(.035,.021,.047);
	ALPHA=.55*(1.-smoothstep(.08,.5,length(UV-.5)));
}
