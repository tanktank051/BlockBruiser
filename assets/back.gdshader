shader_type canvas_item;
uniform vec3 accent;
uniform float strength;
uniform float phase;
void fragment(){
 vec2 uv=UV;
 vec3 bg=vec3(.031,.043,.094);
 bg+=vec3(.0,.13,.22)*exp(-6.*length(uv-vec2(.12,.48)));
 bg+=vec3(.21,.036,.34)*exp(-5.*length(uv-vec2(.86,.43)));
 float y=max(.001,uv.y-.64);
 vec2 p=vec2((uv.x-.5)*7./(y+.1),3./(y+.1));
 vec2 line=abs(fract(p)-.5)/max(fwidth(p),vec2(.0001));
 bg+=vec3(.09,.08,.23)*(1.-smoothstep(.0,1.1,min(line.x,line.y)))*smoothstep(.0,.35,y);
 vec2 star=uv*vec2(80.,50.);
 float h=fract(sin(dot(floor(star),vec2(52.31,73.43)))*425.7);
 bg+=vec3(.35,.52,.9)*smoothstep(.94,1.,h)*(1.-smoothstep(.0,.077,length(fract(star)-.5)));
 if(strength>0.2){
  float r=length((uv-vec2(.42,.5))*vec2(1.35,1.));
  bg+=accent*strength*.105*exp(-2.2*abs(r-.45));
  if(strength>.62){
   vec2 f=(uv+vec2(.003,.029)*phase)*vec2(33.,21.);
   float n=fract(sin(dot(floor(f),vec2(21.54,37.51)))*853.);
   bg+=accent*(strength-.62)*2.*smoothstep(.85,1.,n)*(1.-smoothstep(.01,.08,length(fract(f)-.5)));
   bg+=accent*smoothstep(.82,1.,strength)*.055*pow(.5+.5*cos(r*31.-phase*4.),4.);
  }
 }
 COLOR=vec4(bg,1.);
}
