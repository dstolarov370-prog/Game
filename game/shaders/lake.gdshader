shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;

uniform sampler2D wave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D bathymetry : filter_linear, repeat_disable;
uniform sampler2D scene_color : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 solar = vec3(-.55, .58, .6);
uniform float sky_gain = .75;
uniform float ripple = 1.;
uniform float reflection = 1.;
uniform float rain = 0.;
uniform int quality = 3;
// World XZ, age in simulation seconds, amplitude. Events shared by all waves.
uniform vec4 rings[8];
uniform vec4 vessel = vec4(0.);
varying vec3 world_pos;
varying vec2 swell;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float a = dot(p.xz,vec2(.59,.32)) - TIME * 1.83;
	float b = dot(p.xz,vec2(-.24,.91)) - TIME * 2.31;
	float c = dot(p.xz,vec2(1.52,-.67)) - TIME * 2.98;
	float h = .032*sin(a) + .017*sin(b) + .009*sin(c);
	swell = (vec2(.019,.010)*cos(a) + vec2(-.004,.015)*cos(b) + vec2(.014,-.006)*cos(c)) * ripple;
	VERTEX.y += h * ripple;
	world_pos = p + vec3(0.,h*ripple,0.);
}

float water_depth(vec2 uv, mat4 inv_proj, float near_z) {
	float z = textureLod(scene_depth, uv, 0.).r;
	vec4 pos = inv_proj * vec4(uv*2.-1., mix(near_z, 1., z), 1.);
	return -pos.z / max(pos.w, .00001);
}

vec2 jitter(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031,.103,.0973));
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.xx+p3.yz)*p3.zy);
}

// Trace opaque banks, trunks and the dock. Fall back to the panorama where
// the reflected ray leaves the viewport or crosses foreground geometry.
vec4 bank(vec3 pos, vec3 ray, mat4 proj, mat4 inv_proj, float near_z) {
	int steps = quality == 4 ? 22 : 13;
	float t = .14;
	float prev = .0;
	for(int i=0;i<steps;i++){
		vec3 pt = pos + ray*t;
		vec4 clip = proj*vec4(pt,1.);
		if (clip.w < .01) break;
		vec2 uv = .5 + .5*clip.xy/clip.w;
		vec2 margin = min(uv, 1.-uv);
		if (min(margin.x,margin.y)<.001) break;
		float delta = -pt.z-water_depth(uv,inv_proj,near_z);
		if (delta > .0 && delta < .25 + t * .47) {
			float a = prev;
			float b = t;
			for(int j=0;j<4;j++){
				float m = .5*(a+b);
				vec3 probe = pos+ray*m;
				vec4 h = proj*vec4(probe,1.);
				uv = .5+.5*h.xy/h.w;
				delta = -probe.z - water_depth(uv,inv_proj,near_z);
				if(delta>0.) b = m; else a = m;
			}
			float valid = (1.-smoothstep(.14 + t*.032, .54+t*.09, abs(delta)));
			valid *= smoothstep(.0,.08,min(margin.x,margin.y))*smoothstep(.15,.59,t);
			return vec4(textureLod(scene_color,uv,0.).rgb, valid);
		}
		prev = t;
		t = t*(quality == 4 ? 1.34 : 1.64) + .094;
	}
	return vec4(0.);
}

void fragment(){
	vec2 p = world_pos.xz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
	float d = distance(CAMERA_POSITION_WORLD,world_pos);
	vec2 map_uv = (p*.5 + vec2(384.5,288.5))/vec2(769.,577.);
	float depth = max(.0, world_pos.y - texture(bathymetry,map_uv).r);
	vec2 a = texture(wave,p*vec2(.065,.095)+vec2(.028,.004)*TIME).rg*2.-1.;
	vec2 b = texture(wave,p.yx*vec2(.19,.14)-TIME*vec2(.012,.026)).gr*2.-1.;
	vec2 c = texture(wave,p*vec2(.6,.8)+TIME*vec2(.017,.042)).rg*2.-1.;
	vec2 slope = -swell + (.103*a+.076*b+.049*c)*ripple;
	float froth = 0.;
	if(d<75.){
		for (int i=0;i<8;i++) {
			vec4 e = rings[i];
			if(e.w <= .0) continue;
			vec2 delta = p-e.xy;
			float r = length(delta);
			float s = r - e.z * 1.61;
			float energy = e.w*exp(-e.z*1.57)*exp(-s*s*7.);
			slope += delta/max(.013,r) * sin(s*29.)*energy*.35;
			froth += energy*(.4+.6*smoothstep(.3,.7,a.y+c.x));
		}
		if (rain > 0. && quality >= 2) {
			vec2 cell = p*2.8;
			vec2 seed = jitter(floor(cell));
			float age = fract(TIME * 1.9 + seed.x * 14.);
			vec2 q = fract(cell)-mix(vec2(.32),vec2(.68),seed);
			float r = length(q);
			float s = r-age*.36;
			slope += rain*q/max(.01,r)*sin(93.*s)*exp(-s*s*311.)*(1.-age)*.18;
		}
	}
	// Two diverging bow waves and turbulent prop wash along the channel.
	if(vessel.w>.5){
		vec2 rel = p-vessel.xy;
		float trail = 2.6-rel.y;
		float edge = abs(rel.x)-.25-trail*.317;
		float wake = smoothstep(.0,1.8,trail)*(1.-smoothstep(4.,21.,trail))*vessel.z;
		float energy = exp(-abs(edge)*1.67)*wake;
		slope += vec2(sign(rel.x),.317)*energy*sin(edge*10.+TIME*1.65)*.29;
		froth += energy*(.38+.56*smoothstep(.22,.6,b.x+c.y));
		froth += wake*exp(-rel.x*rel.x*.44)*smoothstep(5.35,6.24,trail)*smoothstep(-.4,.83,a.y+b.y+c.x);
	}
	vec3 n = normalize(vec3(slope.x,1.,slope.y));
	vec3 refl = reflect(-eye,n);
	vec2 uv = vec2(atan(refl.x,refl.z)*.159154943+.5+.27778, acos(clamp(refl.y,-.999,.999))*.318309886);
	vec3 sky = min(textureLod(sky_tex,uv,2.3).rgb,vec3(4.))*sky_gain;
	sky = mix(vec3(.059,.085,.072),sky,smoothstep(-.055,.12,refl.y));
	float facing = clamp(dot(n,eye),.0,1.);
	float fres = .035+.94*pow(1.-facing,4.7);
	float near_z = CLIP_SPACE_FAR;
	float thickness = max(0.,water_depth(SCREEN_UV,INV_PROJECTION_MATRIX,near_z)+VERTEX.z);
	vec2 bend = (mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)).xy;
	vec2 refract_uv = SCREEN_UV + bend*min(.062,thickness*.032)/max(1.,d*.24);
	float shifted = water_depth(refract_uv,INV_PROJECTION_MATRIX,near_z)+VERTEX.z;
	if (shifted<=0.) refract_uv=SCREEN_UV;
	vec3 bottom = textureLod(scene_color,refract_uv,0.).rgb;
	vec3 absorb = exp(-vec3(1.06,.64,.74)*min(thickness,14.));
	vec3 deep = vec3(.017,.058,.055)*(.51+solar.y*.77);
	vec3 shallows = vec3(.081,.113,.061)*(.54+solar.y);
	vec3 scatter = mix(shallows,deep,smoothstep(.07,2.05,depth));
	vec3 lake = mix(scatter,bottom,absorb);
	if(quality>=3 && refl.y>0. && d<145.){
		vec4 mirror = bank(VERTEX, mat3(VIEW_MATRIX)*refl, PROJECTION_MATRIX,INV_PROJECTION_MATRIX,near_z);
		sky = mix(sky,mirror.rgb,mirror.a*(1.-smoothstep(105.,145.,d)));
	}
	float wash = smoothstep(.2,.8,c.x+b.y+.31*sin(depth*64.-TIME*2.2));
	float foam = clamp(froth + (.18+.82*wash)*(1.-smoothstep(.004,.114,depth))*.64,0.,1.);
	float sun = max(dot(refl,solar),0.);
	vec3 glint = vec3(1.,.84,.62)*(13.*pow(sun,950.)+.28*pow(sun,67.))*(1.-rain*.91);
	ALBEDO = vec3(.003,.008,.006)+vec3(.33,.38,.32)*foam;
	EMISSION = mix(lake,sky,fres*reflection)+glint*reflection;
	NORMAL = normalize(mat3(VIEW_MATRIX)*n);
	ROUGHNESS = .14 + .24*foam + .062*rain;
	SPECULAR = .18;
	ALPHA = 1.;
}
