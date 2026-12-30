shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

float ridge(float x){
	return sin(x)*.5+sin(2.7*x)*.18+sin(6.4*x)*.09+sin(17.*x)*.035+sin(73.*x)*.012;
}

void fragment(){
	vec2 p=(UV-.5)*vec2(64.,-49.)+vec2(0.,15.);
	float d=length(p-vec2(0.,.2));
	vec3 sky=mix(vec3(1.,.64,.39),vec3(.41,.24,.40),smoothstep(-2.,8.,p.y));
	sky+=vec3(.36,.085,.015)*exp(-.37*abs(d-2.25));
	float haze=.025*sin(p.y*11.+ridge(p.x*.35))+ .04*ridge(p.y*2.+p.x*.1);
	sky+=haze*(1.-smoothstep(3.,8.,p.y));
	vec3 solar=mix(vec3(1.12,.105,.048),vec3(1.6,.47,.095),smoothstep(-2.,2.,p.y));
	sky=mix(sky,solar,1.-smoothstep(2.22,2.26,d));
	for (int i=0;i<4;i++){
		float k=float(i);
		float h=-1.55-k*.46+ridge(p.x*(.52+.19*k)+k*7.)*1.48+abs(p.x)*.18;
		vec3 rock=mix(vec3(.79,.38,.39),vec3(.11,.075,.16),k/3.);
		rock+=vec3(.16,.10,.06)*smoothstep(0.,1.2,h-p.y);
		sky=mix(sky,rock,1.-smoothstep(h-.018,h+.018,p.y));
	}
	float bank=-1.94+.10*ridge(p.x*1.4)+.13*abs(p.x);
	sky=mix(sky,vec3(.265,.17,.23)+.024*ridge(p.x*2.3+p.y*3.),1.-smoothstep(bank-.02,bank+.02,p.y));
	ALBEDO=sky;
}
