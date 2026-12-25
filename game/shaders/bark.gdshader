shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform sampler2D color_tex: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D data_tex: filter_linear_mipmap_anisotropic;
uniform bool birch=false;
uniform float reach=80.;
varying float height;
void vertex(){
	height=VERTEX.y;
	if(distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz)>reach+.55) VERTEX=vec3(0.);
}
void fragment(){
	vec2 uv=UV*vec2(1.9,1.25);
	vec4 d=texture(data_tex,uv);
	vec3 albedo=texture(color_tex,uv).rgb;
	if(birch){
		float c=smoothstep(.02,.126,albedo.g*.89+albedo.r*.11);
		albedo=mix(vec3(.045,.035,.026),vec3(.63,.615,.561),.95*c)*mix(.61,1.,smoothstep(.5,3.2,height));
	}
	ALBEDO=albedo*COLOR.rgb*mix(.46,1.08,smoothstep(-.3,.78,height));
	NORMAL_MAP=vec3(d.rg,1.);
	NORMAL_MAP_DEPTH=1.1;
	ROUGHNESS=max(d.b,.76);
	AO=d.a;
}
