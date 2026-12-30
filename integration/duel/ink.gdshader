shader_type canvas_item;
uniform float t;
uniform float aspect;
uniform vec2 sun;
uniform vec2 start;
uniform vec2 finish;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.1,79.2)))*7851.27);}
void fragment(){
	vec3 scene=texture(TEXTURE,UV).rgb;
	float noise=hash(floor(UV*vec2(1250.,750.)));
	float l=dot(scene,vec3(.299,.587,.114));
	float wash=smoothstep(.26,.43,l+noise*.055);
	// Keep the initial ink impression monochrome without a flash inversion.
	float pigment=smoothstep(.08,.15,t);
	float margin=smoothstep(.125,.205,UV.y+noise*.025);
	wash=mix(1.,wash,margin);
	vec3 paper=mix(vec3(.035,.025,.04),mix(vec3(.95),vec3(.98,.945,.85),pigment),wash);
	float r=length((UV-sun)*vec2(aspect,1.));
	paper=mix(paper,vec3(.74,.023,.048),pigment*wash*(1.-smoothstep(.15,.153,r)));
	vec2 axis=finish-start;
	float u=clamp(dot(UV-start,axis)/max(dot(axis,axis),.001),0.,1.);
	float thick=(.005+.013*noise)*sin(u*3.14159);
	if(u<smoothstep(.05,.35,t) && length(UV-mix(start,finish,u))<thick)paper=vec3(.018);
	COLOR=vec4(paper*(.93+.07*noise),1.-smoothstep(.52,.93,t));
}
