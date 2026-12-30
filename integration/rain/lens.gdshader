shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float blue;
uniform bool soft;
uniform bool mono;
uniform float streak;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv-.5;
	float edge=smoothstep(.055,.48,dot(p,p));
	vec3 c=textureLod(frame,uv,0.).rgb;
	// Bounded unsharp mask keeps bright rooflines and foliage from ringing.
	vec2 dx=vec2(SCREEN_PIXEL_SIZE.x,0.);
	vec2 dy=vec2(0.,SCREEN_PIXEL_SIZE.y);
	vec3 avg=.25*(textureLod(frame,uv+dx,0.).rgb+textureLod(frame,uv-dx,0.).rgb
		+textureLod(frame,uv+dy,0.).rgb+textureLod(frame,uv-dy,0.).rgb);
	c+=clamp((c-avg)*.47,vec3(-.035),vec3(.035));
	if(soft && edge>.01){
		vec2 d=SCREEN_PIXEL_SIZE*1.7*edge;
		vec3 b=textureLod(frame,uv+d,0.).rgb+textureLod(frame,uv-d,0.).rgb;
		b+=textureLod(frame,uv+vec2(d.x,-d.y),0.).rgb+textureLod(frame,uv+vec2(-d.x,d.y),0.).rgb;
		c=mix(c,b*.25,edge*.42);
	}
	if(streak>.01){
		vec2 v=p*streak*.014*edge;
		c=.55*c+.225*(textureLod(frame,uv-v,0.).rgb+textureLod(frame,uv-2.*v,0.).rgb);
	}
	float l=dot(c,vec3(.2126,.7152,.0722));
	c+=vec3(-.024,.008,.042)*(1.-smoothstep(.12,.7,l))*(.65+.65*blue);
	c+=vec3(.035,.012,-.024)*smoothstep(.45,.93,l);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
	if(mono){
		float silver=smoothstep(.015,.985,l);
		float grit=fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.99,78.23))+(soft?floor(TIME*18.):0.))*43758.54);
		c=vec3(.029+silver*.964+.046*(grit-.5));
		edge*=1.32;
	}
	COLOR=vec4(c*(1.-.22*edge)+grain*.014,1.);
}
