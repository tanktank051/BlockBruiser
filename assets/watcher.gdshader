shader_type canvas_item;
uniform vec2 gaze;
uniform float blink;
uniform float happy;
uniform float bank;
uniform float flip;
uniform vec3 tint;
uniform float worried;
uniform float angry;
uniform float sleepy;
uniform float stars;
uniform float tears;
uniform float age;
uniform vec4 mask_rect;

float cube(vec3 p){
	vec3 q=abs(p)-vec3(.445,.445,.375);
	return length(max(q,vec3(0.0)))+min(max(q.x,max(q.y,q.z)),0.0)-.22;
}

mat2 turn(float t){
	float s=sin(t), c=cos(t);
	return mat2(vec2(c,s),vec2(-s,c));
}
vec3 local(vec3 p){
	p.xy=turn(-bank)*p.xy;
	p.xz=turn(.46*gaze.x)*p.xz;
	p.yz=turn(.40*gaze.y+flip)*p.yz;
	return p;
}
void fragment(){
	vec2 uv=(UV-.5)*2.5;
	vec3 ray=local(vec3(0.,0.,-1.));
	vec3 p=local(vec3(uv,1.35));
	float d=1.;
	float nearest=1.;
	for(int i=0;i<24;i++){
		d=cube(p);
		nearest=min(nearest,d);
		if(d<.001 || d>2.) break;
		p+=ray*d;
	}
	vec3 ice=tint;
	vec4 col=vec4(ice,.38*exp(-9.*nearest));
	if(d<.005){
		vec2 e=vec2(.002,0.);
		vec3 n=normalize(vec3(cube(p+e.xyy)-cube(p-e.xyy),cube(p+e.yxy)-cube(p-e.yxy),cube(p+e.yyx)-cube(p-e.yyx)));
		vec3 light=local(normalize(vec3(-.5,-.85,.58)));
		float diff=max(0.,dot(n,light));
		float rim=pow(1.-clamp(dot(n,-ray),0.,1.),3.);
		vec3 shell=mix(mix(vec3(.015,.16,.76),ice*.58,.56),ice,clamp(.45+diff*.63-p.y*.46,0.,1.));
		shell+=vec3(.38,.57,.67)*rim+vec3(.95)*pow(max(0.,dot(n,normalize(light-ray))),32.);
		vec2 face=p.xy-gaze*.052;
		float front=smoothstep(.72,1.,n.z);
		vec3 skin=mix(mix(ice,vec3(1.),.24),mix(ice,vec3(1.),.90),1.-smoothstep(.06,.68,length(p.xy)));
		vec3 rgb=mix(shell,skin,front);
		vec2 eye=vec2(abs(face.x)-.243,face.y+.042);
		vec2 normal_eye=eye*vec2(1.,.86/max(.09,1.-blink));
		float oval=length(normal_eye)-.103-.016*worried;
		float arch=length(vec2(eye.x,eye.y-.02+max(0.,.068-8.*eye.x*eye.x))-vec2(clamp(eye.x,-.083,.083),0.))-.024;
		float eyes=mix(oval,arch,happy);
		eyes=mix(eyes,length(vec2(max(0.,abs(eye.x)-.079),eye.y))-.019,sleepy);
		vec2 star=eye*vec2(1.,-1.);
		float shape=length(star)-.099-.039*cos(5.*atan(star.x,star.y));
		eyes=mix(eyes,shape,stars);
		vec2 lip=face-vec2(0.,.037+.083*worried);
		lip.y*=1.-2.*worried;
		float smile=length(lip-vec2(clamp(lip.x,-.064,.064),sqrt(max(0.,.004096-lip.x*lip.x))))-.024;
		smile=mix(smile,length(lip)-.038,sleepy);
		rgb=mix(rgb,vec3(.055,.042,.105),front*(1.-smoothstep(-.009,.009,min(eyes,smile))));
		float brow=abs(eye.y+.16+eye.x*.6);
		if(angry>.5 && abs(eye.x)<.13 && brow<.028 && front>.8){rgb=vec3(.06,.03,.1);}
		vec2 spark=normal_eye+vec2(.031*sign(face.x),.036);
		rgb+=vec3(.8,.96,1.)*(1.-smoothstep(.012,.026,length(spark)))*front*(1.-happy)*(1.-blink)*(1.-stars)*(1.-sleepy);
		rgb=mix(rgb,vec3(1.,.42,.71),.58*front*exp(-length((eye-vec2(.042,.195))*vec2(11.,24.))));
		rgb=mix(rgb,vec3(1.,.79,.02),stars*front*(1.-smoothstep(-.03,-.015,eyes)));
		vec2 tear=(eye-vec2(0.,.12+.32*fract(age*1.35)))*vec2(1.,.62);
		rgb=mix(rgb,vec3(.025,.56,1.),tears*front*(1.-smoothstep(.032,.045,length(tear))));
		col=vec4(rgb,1.);
	}
	if(SCREEN_UV.x>mask_rect.x && SCREEN_UV.y>mask_rect.y && SCREEN_UV.x<mask_rect.z && SCREEN_UV.y<mask_rect.w){ col.a=0.; }
	COLOR=vec4(col.rgb,col.a*COLOR.a);
}
