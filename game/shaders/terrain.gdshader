shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D coverage : filter_linear_mipmap,repeat_disable;
uniform sampler2D flora : filter_linear_mipmap,repeat_disable;
uniform sampler2D turf_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_n : filter_linear_mipmap_anisotropic;
uniform sampler2D path_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D path_n : filter_linear_mipmap_anisotropic;
uniform sampler2D scrub_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scrub_n : filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_n : filter_linear_mipmap_anisotropic;
uniform sampler2D forest_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D forest_n : filter_linear_mipmap_anisotropic;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic;
uniform float wet=0.0;
uniform float mip_bias=0.0;
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 coords=pos.xz;
	vec2 uv=coords/vec2(1536.,1152.)+.5;
	vec4 weights=texture(coverage,uv);
	vec4 info=texture(flora,uv);
	float d=length(CAMERA_POSITION_WORLD-pos);
	vec2 uv0=coords/3.75+vec2(.1,.28);
	vec2 uv1=vec2(dot(coords,vec2(.825,.565)),dot(coords,vec2(-.565,.825)))/3.18;
	vec2 uv2=coords/3.98;
	vec2 uv3=coords/6.66;
	vec2 uv4=coords/4.7;
	vec2 uv5=coords/5.26+pos.y*.023;
	float tr=weights.r;
	float dry=clamp(weights.b*1.28-.19,0.,1.);
	float wood=smoothstep(.27,.89,weights.a);
	float rock=smoothstep(.04,.34,1.-norm.y);
	float road=smoothstep(.08,.82,weights.g);
	vec4 a=texture(turf_d,uv0,mip_bias)*vec4(1.12,1.04,.88,1.);
	vec4 n=texture(turf_n,uv0,mip_bias);
	vec4 dry_col=texture(scrub_d,uv1,mip_bias);
	dry=clamp(dry+(dry_col.g-.25)*.62,0.,1.);
	a=mix(a,dry_col*vec4(.46,.50,.42,1.),dry);
	n=mix(n,texture(scrub_n,uv1,mip_bias),dry);
	if(wood>.01){
		a=mix(a,texture(forest_d,uv4,mip_bias)*vec4(1.23,1.37,1.17,1.),wood);
		n=mix(n,texture(forest_n,uv4,mip_bias),wood);
	}
	if(tr>.001){
		vec4 path=texture(path_d,uv2,mip_bias);
		float rut=clamp(tr+tr*(1.-tr)*3.2*(path.g-.08),0.,1.);
		a=mix(a,path*vec4(1.09,1.19,1.31,1.),rut);
		n=mix(n,texture(path_n,uv2,mip_bias),rut);
	}
	if(road>.01){
		vec3 ash=texture(asphalt_d,uv3,mip_bias).rgb;
		a.rgb=mix(a.rgb,mix(ash,vec3(dot(ash,vec3(.24,.54,.22))),.68)*vec3(.43,.52,.57),road);
		n=mix(n,texture(asphalt_n,uv3,mip_bias),road);
		vec2 alt=vec2(dot(coords,vec2(.75,.66)),dot(coords,vec2(-.66,.75)))/13.47;
		float tar=texture(asphalt_d,alt,mip_bias).r;
		a.rgb*=mix(.66,1.32,smoothstep(.05,.35,tar));
		a.rgb+=vec3(.28,.27,.21)*pow(info.r,1.75)*road;
	}
	if(rock>.01){
		a=mix(a,texture(rock_d,uv5,mip_bias)*vec4(.67,.66,.6,1.),rock);
		n=mix(n,texture(rock_n,uv5,mip_bias),rock);
	}
	float damp=max(1.-smoothstep(1.37,2.34,pos.y),wet);
	float macro=texture(turf_d,coords/28.,1.).g;
	float variation=mix(.68,1.20,info.g)*(.86+clamp(macro*1.7,0.,.40));
	ALBEDO=a.rgb*variation*mix(1.,.54,damp);
	AO=n.a;
	ROUGHNESS=clamp(mix(.88,n.b,.82)-damp*.36,.22,1.);
	vec2 xy=(n.xy*2.-1.)*(1.-smoothstep(32.,135.,d)*.65);
	vec3 world_n=normalize(norm+vec3(xy.x,0.,-xy.y)*1.05);
	NORMAL=normalize((VIEW_MATRIX*vec4(world_n,0.)).xyz);
	SPECULAR=.26+damp*.15;
}
