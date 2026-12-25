shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_tex: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D data_tex: filter_linear_mipmap_anisotropic;
uniform sampler2D stains: filter_linear_mipmap;
uniform vec2 scale_uv=vec2(.4,.4);
uniform float metalness=0.;
uniform float saturation=1.;
uniform float bright=1.;
uniform float rough_bias=0.;
uniform float normal_scale=1.;
uniform float stain_amount=.18;
uniform float mip_bias=0.;
uniform float glow=0.;
uniform float painted=0.;
varying vec3 world_p;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=UV*scale_uv;
	vec4 data=texture(data_tex,uv,mip_bias);
	vec3 base=texture(base_tex,uv,mip_bias).rgb;
	float luma=dot(base,vec3(.28,.56,.16));
	base=mix(vec3(luma),base,saturation)*bright;
	vec3 dirt=texture(stains,UV*.2+world_p.xz*.064).rgb;
	float grime=clamp((dirt.r-.42)*1.86,0.,1.);
	vec3 tint=COLOR.rgb;
	vec3 surface=base*tint;
	float scratch=smoothstep(.17,.38,dirt.b*(1.-data.b*.57)+data.g*.19);
	if(painted>0.){
		surface=mix(surface,tint*(.79+luma*.62),painted*.93);
		surface=mix(surface,base*vec3(.8,.64,.52),smoothstep(.41,.82,dirt.r*scratch)*painted);
	}
	float dirtiness=stain_amount*(grime+pow(1.-COLOR.a,2.)*1.7);
	surface*=mix(vec3(1.),vec3(.47,.40,.275),clamp(dirtiness,0.,1.));
	ALBEDO=surface;
	EMISSION=surface*glow;
	NORMAL_MAP=vec3(data.xy,1.);
	NORMAL_MAP_DEPTH=normal_scale;
	ROUGHNESS=clamp(data.b+rough_bias+.12*dirtiness,.11,1.);
	METALLIC=clamp(metalness*(1.-dirtiness*.38),0.,1.);
	AO=data.a*mix(.41,1.,COLOR.a);
	SPECULAR=.36;
}
