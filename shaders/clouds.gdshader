shader_type sky;
uniform float daylight;
uniform float storm;
uniform float drift;
uniform int layers = 4;
uniform vec3 sun_dir;
float hash(vec2 p){
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
	           mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float field(vec2 p){
	float n=0., a=.55;
	for(int i=0;i<5;i++){
		if(i>=layers){break;}
		n+=a*noise2(p);
		p=mat2(vec2(1.7,1.2),vec2(-1.2,1.7))*p;
		a*=.52;
	}
	return n;
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(d.y,0.);
	float s=max(dot(d,sun_dir),0.);
	vec3 edge=mix(vec3(.15,.14,.3),mix(vec3(1.,.56,.35),vec3(.82,.89,1.),daylight),smoothstep(0.,.4,daylight));
	vec3 c=mix(edge,mix(vec3(.013,.017,.07),vec3(.06,.24,.56),daylight),smoothstep(0.,.65,h));
	c+=vec3(1.,.74,.42)*(pow(s,28.)*.65+smoothstep(.9994,.99965,s)*2.);
	vec2 p=d.xz*1.65/(h+.11)+vec2(drift,0.);
	float n=field(p)+storm*.25;
	float light=layers>2 ? clamp(.5+4.*(n-field(p+sun_dir.xz*.12)-storm*.25),0.,1.) : .6;
	vec3 cloud=mix(vec3(.24,.29,.43),edge+vec3(.23),light)*(.27+.73*daylight);
	COLOR=mix(c,cloud,smoothstep(.36,.68,n)*smoothstep(0.,.09,h))*(1.-storm*.46);
}
