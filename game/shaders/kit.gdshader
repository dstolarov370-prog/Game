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
uniform bool visor=false;
uniform bool field_grade=false;
uniform vec2 pattern_offset=vec2(0.);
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
	vec2 uv=UV*repetition+pattern_offset;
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
	if(substrate==2){
		// Fabric folds use model coordinates so the shading follows the pose.
		float crease = sin(local_p.y*142.+sin(local_p.z*42.)*1.28+sin(local_p.x*36.));
		float tension = smoothstep(.05,.53,abs(local_n.y));
		paint *= 1.-.19*pow(1.-abs(crease),2.)*tension;
		paint *= .92+.15*texture(finish,uv*4.1).r;
		if(!hands && camouflage>0. && abs(local_p.x)>.204 && local_p.z>-.21){
			float band = abs(local_p.y-1.34+.045*local_p.z);
			vec3 tape = field_grade?vec3(.145,.102,.04):vec3(.046,.085,.079);
			paint=mix(paint,tape*(.86+.29*coat.x),1.-smoothstep(.015,.017,band));
			paint*=.64+.36*smoothstep(.0,.002,abs(band-.014));
		}
	}
	vec3 base=paint*cover;
	if(!hands && local_p.y<.52){
		float grime = (1.-smoothstep(.07,.52,local_p.y))*smoothstep(.24,.66,coat.g);
		base=mix(base,vec3(.064,.045,.028),grime*.53);
		rough+=grime*.09;
	}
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
	if(visor){
		// Anti-reflective coating with a faint layer of dust at the edges.
		ALBEDO=mix(vec3(.009,.027,.032),vec3(.044,.088,.086),grazing);
		METALLIC=.56;
		ROUGHNESS=.118+.092*coat.b;
		SPECULAR=.79;
		EMISSION=vec3(.012,.036,.041)*smoothstep(-.05,.29,local_n.y);
	}
}
