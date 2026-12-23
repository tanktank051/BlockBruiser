shader_type canvas_item;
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
 COLOR=vec4(bg,1.);
}
