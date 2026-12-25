shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D tex: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float strength=.095;
uniform bool fir=false;
uniform bool distant=false;
uniform float reach=100.;
uniform float wind_power=1.;
varying float range;
varying vec3 tint;
varying vec3 to_sun;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float s=length(MODEL_MATRIX[1].xyz);
	vec3 delta=MAIN_CAM_INV_VIEW_MATRIX[3].xyz-p;
	range=length(delta);
	float brown=INSTANCE_CUSTOM.r;
	tint=mix(vec3(.89,1.,.8),vec3(1.51,.99,.58),brown);
	if(!fir && brown>.72){
		tint=mix(tint,vec3(2.14,.77,.32),smoothstep(.72,1.,brown));
	}
	tint*=INSTANCE_CUSTOM.g;
	if(distant){
		vec3 f=normalize(vec3(delta.x,.0001,delta.z));
		vec3 rt=normalize(cross(vec3(0.,1.,0.),f));
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(rt*s,0.),vec4(0.,s,0.,0.),vec4(f*s,0.),vec4(p,1.));
		if(INSTANCE_CUSTOM.b>.51) UV.x=1.-UV.x;
		NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.0,1.,.0));
		if(range<reach-.5){VERTEX=vec3(0.);}
	}else{
		if(range>reach+.5){VERTEX=vec3(0.);}
		tint*=COLOR.rgb;
		float amt=clamp(VERTEX.y*.11,0.,1.);
		float phase=TIME*1.8+dot(p.xz,vec2(.64,.23))+VERTEX.y*.7;
		VERTEX.xz+=vec2(sin(phase)+.5*sin(phase*1.45),cos(phase*.75))*(amt*strength*wind_power);
	}
}
void fragment(){
	vec4 texel=texture(tex,UV,-.29);
	float threshold=fir?.30:.41;
	if(distant){threshold=mix(.34,.18,smoothstep(200.,480.,range));}
	else{threshold-=smoothstep(18.,120.,range)*.086;}
	ALPHA=texel.a;
	ALPHA_SCISSOR_THRESHOLD=threshold;
	vec3 col=texel.rgb*tint;
	float grey=dot(col,vec3(.29,.58,.13));
	col=mix(col,vec3(grey)*vec3(1.03,1.,.97),fir?.14:.31);
	ALBEDO=col*vec3(1.15,1.01,1.02)*(distant?.91:1.0);
	vec3 up=normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.));
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	NORMAL=normalize(mix(n,up,distant?.78:.56));
	ROUGHNESS=.89;
	EMISSION=ALBEDO*(distant?.021:.071);
	BACKLIGHT=ALBEDO*.63;
}
