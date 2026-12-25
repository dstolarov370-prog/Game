shader_type canvas_item;
render_mode unshaded;
uniform float ratio=1.7777;
uniform bool optic=false;
uniform float strain=0.;
uniform float impact=0.;
uniform float moisture=0.;
uniform float plunge=0.;
uniform float now=0.;
float rand(vec2 v) {return fract(sin(dot(v,vec2(12.719,19.353)))*4375.854);}
void fragment(){
	vec2 uv=(UV-.5)*vec2(ratio,1.);
	float radius=length(uv);
	float vign=smoothstep(.26,.78,length(UV-.5));
	float a=vign*(.22+strain*.45)+smoothstep(.28,.37,abs(UV.y-.5))*.018;
	vec3 col=vec3(.017,.022,.021);
	if(optic){
		float k=smoothstep(.293,.298,radius);
		float shade=mix(.0,.32,smoothstep(.359,.493,radius));
		float glass=smoothstep(.18,.3,radius)*.34;
		a+=mix(.041+glass,shade,k);
		col+=mix(vec3(.044,.087,.081),vec3(.004),k);
		float gleam=smoothstep(.22,.297,radius)*clamp(dot(normalize(uv+vec2(.0001)),vec2(-.71,-.71)),0.,1.);
		col+=vec3(.145,.13,.11)*gleam*(1.-k);
	}
	float blot=rand(floor(UV*vec2(93.,69.)));
	float hits=smoothstep(.25,.73,(length(UV-.5)+.04*blot))*(impact*.81+strain*.17);
	col=mix(col,vec3(.265,.024,.009),min(1.,hits*3.));
	a+=hits;
	if(plunge>0.){
		float splash=smoothstep(.31,.5,uv.y+sin(uv.x*15.+now*4.)*.018);
		col=mix(col,vec3(.06,.18,.19),splash*.82);
		a+=splash*.38;
	}
	if(moisture>0.){
		vec2 water=vec2(uv.x,uv.y-now*.11)*21.;
		float speck=rand(floor(water));
		vec2 shift=fract(water)-vec2(.5);
		float spot=(1.-smoothstep(.0,.056,length(shift*vec2(1.,.57))));
		col+=vec3(.26)*spot*step(.83,speck);
		a+=spot*moisture*.26*step(.83,speck);
	}
	COLOR=vec4(col,min(a,.9));
}
