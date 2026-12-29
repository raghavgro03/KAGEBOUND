shader_type spatial;
render_mode cull_disabled;
uniform bool still;
uniform vec2 draft;
uniform float pace;
void vertex(){
	float t=UV.y;
	float x=UV.x-.5;
	float phase=still ? 0. : TIME*3.2;
	float pleat=sin(x*27.+t*1.3)*.013+sin(x*54.)*.004;
	VERTEX.x*=.93+.22*t;
	if(!still){
		VERTEX.x+=t*t*(draft.x*.085+.045*sin(phase*2.-5.*t));
		VERTEX.z+=t*t*(pace*.27+draft.y*.036);
		VERTEX.y+=t*t*pace*.16;
	}
	VERTEX.x+=t*t*(.08+.066*sin(phase-5.*t));
	VERTEX.z+=pleat-.19*x*x-.105*exp(-t*24.)+.17*t*t+.047*t*sin(phase-t*7.+x*3.);
	VERTEX.y-=.075*abs(x)+.028*t*sin(x*11.);
	NORMAL=normalize(vec3(.74*x-.34*cos(x*27.+t*1.3),.4*t,1.));
}
void fragment(){
	float x=abs(UV.x-.5);
	if(UV.y>.57 && x<.045*(UV.y-.57)) discard;
	vec2 p=(UV-vec2(.5,.285))*vec2(1.,1.73);
	float r=length(p);
	float band=abs(r-.183);
	float petal=abs(r-.102-.043*cos(5.*atan(p.x,p.y)));
	float edge=min(.5-x,(1.-UV.y)*1.73);
	float mark=min(min(band,petal),min(abs(edge-.028),abs(edge-.057)));
	float gilt=1.-smoothstep(.006,.015,mark);
	float weave=.87+.08*sin(UV.x*375.)*sin(UV.y*510.);
	vec3 dye=mix(vec3(.34,.014,.009),vec3(.085,.005,.012),smoothstep(.15,1.,UV.y));
	EMISSION=vec3(.013,.001,.001)+vec3(.055,.028,.002)*gilt;
	ALBEDO=mix(dye,vec3(.95,.55,.125),gilt)*weave;
	ROUGHNESS=.62-.3*gilt;
	METALLIC=.32*gilt;
}
