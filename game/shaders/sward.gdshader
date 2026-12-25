shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D tex: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float reach=55.;
uniform float wind_power=1.;
varying vec3 tint;
varying float d;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	d=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,world);
	float tip=clamp(1.-UV.y,0.,1.);
	float gust=.8*sin(dot(world.xz,vec2(.49,.57))+TIME*1.53)+.4*sin(TIME*2.41+world.x*.98)+.14*sin(TIME*4.8+world.z*1.36);
	VERTEX.xz+=vec2(.93,.196)*gust*tip*tip*.155*wind_power;
	VERTEX.y*=1.-smoothstep(reach*.67,reach,d);
	if(d>reach+.6){VERTEX=vec3(0.);}
	tint=mix(vec3(.72,.88,.54),vec3(1.34,1.13,.76),INSTANCE_CUSTOM.r)*INSTANCE_CUSTOM.g;
	tint*=mix(.38,.91,tip);
}
void fragment(){
	vec4 c=texture(tex,UV,-.32);
	ALPHA=c.a;
	ALPHA_SCISSOR_THRESHOLD=mix(.38,.185,smoothstep(5.,reach*.84,d));
	vec3 col=c.rgb*tint;
	ALBEDO=mix(col,vec3(dot(col,vec3(.28,.56,.16))),.13)*vec3(.62,.72,.64);
	ROUGHNESS=.95;
	BACKLIGHT=col*.31;
	NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)*.45+mat3(VIEW_MATRIX)*vec3(0.,.84,0.));
}
