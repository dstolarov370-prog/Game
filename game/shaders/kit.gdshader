shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform sampler2D detail : filter_linear_mipmap_anisotropic;
uniform int substrate = 0;
uniform float repetition=2.;
uniform float metal=.62;
uniform float dull=.4;
uniform float scratches=.76;
uniform float grain=.32;
uniform float gain=1.;
uniform vec3 hue : source_color = vec3(1.);
uniform float camouflage=0.;
uniform float speckle=0.;
uniform float lum=0.;
uniform bool hands=false;
uniform float ads=0.;
uniform float camera_gain=1.;
varying vec3 local_n;
varying vec3 local_p;
void vertex(){
	local_n=NORMAL;
	local_p=VERTEX;
	{
		POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
		if(hands) POSITION.xy*=camera_gain;
	}
}
void fragment(){
	// Clear only the view-model inside the exit pupil of the 4x optic.
	if (hands && ads > .5 && length((FRAGCOORD.xy-.5*VIEWPORT_SIZE)/VIEWPORT_SIZE.y)<.296) discard;
	vec2 uv=UV*repetition;
	vec3 coat=texture(finish,uv).rgb;
	vec4 micro=texture(detail,uv*(substrate==0 ? .32 : .82));
	vec3 tint=COLOR.rgb*hue;
	float cover=mix(.84,1.10,coat.g);
	vec3 paint=tint*gain;
	float rough=dull+(coat.r-.5)*.11+(coat.g-.5)*.15;
	float grazing=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	float abrasion=0.;
	if(substrate==0){
		float nick=pow(coat.b,1.44)*.74;
		float edge=smoothstep(.59,.98,coat.r)*grazing*.16;
		float scuff=smoothstep(.69,1.,coat.r*.77+coat.g*.38)*.037;
		abrasion=clamp(scratches*(nick+scuff+edge),0.,.64);
		paint=mix(paint*(.69+coat.r*.54),vec3(.307,.301,.276),abrasion);
		rough-=abrasion*.26;
	}else if(substrate==1){
		paint*=mix(.41,1.55,coat.r)*(.83+coat.g*.29);
		paint=mix(paint,vec3(.47,.292,.112),coat.b*scratches*.36);
	}else if(substrate==2){
		vec3 patch=mix(vec3(.49,.52,.44),vec3(1.),smoothstep(.29,.324,coat.g));
		patch=mix(patch,vec3(1.32,1.24,.94),smoothstep(.664,.68,coat.b));
		patch=mix(patch,vec3(.34,.354,.264),smoothstep(.81,.84,coat.g));
		paint*=mix(vec3(1.),patch,camouflage)*(.694+coat.r*.451);
		cover=.89+coat.b*.18;
	}else if(substrate==3){
		paint*=.82+coat.g*.24+micro.b*.11;
	}else if(substrate==4){
		paint*=vec3(.89+.31*coat.g,.89+.185*coat.g,.83+.124*coat.g);
	}
	vec3 base=paint*cover;
	float edge_dark=pow(1.-abs(local_n.y),3.);
	base*=1.-.048*edge_dark;
	if(!hands){
		base*=substrate==2 ? .53 : (substrate==3 ? .56 : .86);
		if(camouflage>0.) base=mix(base,vec3(dot(base,vec3(.26,.51,.23))),.29);
	}
	if(hands){
		base*=substrate==2 ? .403 : (substrate==3 ? .49 : (substrate==1 ? .59 : .866));
		base*=mix(1.,.738,smoothstep(.1,.32,-local_p.z));
		if(substrate==2 || substrate==3) base*=.66+.41*smoothstep(.016,.07,abs(local_p.x));
	}
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=clamp(rough*.88+micro.b*.12,.08,1.);
	SPECULAR=.43;
	RIM=.027;
	RIM_TINT=.18;
	NORMAL_MAP=vec3(micro.xy,1.);
	NORMAL_MAP_DEPTH=grain;
	AO=mix(.71,1.,micro.a);
	EMISSION=base*lum;
}
