shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D wave : filter_linear_mipmap_anisotropic;
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable;
uniform float sky_turn=0.;
uniform vec3 solar=vec3(-.55,.58,.6);
uniform float sky_gain=.75;
uniform float ripple=1.;
uniform float reflection=1.;
varying vec3 world_pos;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=sin(world_pos.x*.75+TIME*1.17)*.012+cos(world_pos.z*1.35+TIME)*.012;
}
void fragment(){
	vec2 p=world_pos.xz;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_pos);
	vec2 a=texture(wave,p*vec2(.065,.095)+vec2(.028,.004)*TIME).rg*2.-1.;
	vec2 b=texture(wave,p.yx*vec2(.19,.14)-TIME*vec2(.012,.026),.1).gr*2.-1.;
	vec2 c=texture(wave,p*vec2(.6,.8)+TIME*vec2(.017,.042),.25).rg*2.-1.;
	vec2 xz=(a*.105+b*.081+c*.044)*ripple;
	vec3 n=normalize(vec3(xz.x,1.,xz.y));
	vec3 r=reflect(-eye,n);
	vec2 u=vec2(atan(r.x,r.z)*.159154943+.5+sky_turn, acos(clamp(r.y,-.999,.999))*.318309886);
	vec3 env=textureLod(sky_tex,u,2.75).rgb;
	env=mix(vec3(.09,.107,.092),min(env,vec3(3.5))*sky_gain,smoothstep(-.055,.155,r.y));
	float fres=pow(1.-max(dot(n,eye),.0),4.);
	float sun=max(dot(r,solar),0.);
	ALBEDO=mix(vec3(.012,.034,.028),vec3(.015,.022,.012),fres);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ROUGHNESS=.19;
	SPECULAR=.23;
	METALLIC=.19;
	EMISSION=env*(.04+fres*.48)*reflection+vec3(1.,.84,.65)*(28.*pow(sun,850.)+.24*pow(sun,54.))*reflection;
}
