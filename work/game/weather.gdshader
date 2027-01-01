shader_type canvas_item;
render_mode unshaded;
uniform sampler2D poster : source_color, filter_linear_mipmap;
uniform sampler2D steel : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 cursor=vec2(0.);
uniform float faction=0.;
uniform float page_shade=0.;
uniform float motion=1.;
float hash(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float rain(vec2 uv,float n,float t) {
 vec2 q=vec2(uv.x+uv.y*.062,uv.y)*vec2(n*7.,n*.21);
 float id=floor(q.x);
 q.y-=t*(2.35+hash(vec2(id,33.))*1.5);
 q.y+=hash(vec2(id,4.))*9.;
 vec2 f=fract(q)-.5;
 float r=hash(floor(q));
 float x=abs(f.x+.27-r*.56);
 return (1.-smoothstep(.001,.026*n*.028,x))*(1.-smoothstep(.0,.125,abs(f.y)))*step(.63,r);
}
void fragment(){
 float t=TIME*motion;
 vec2 uv=UV;
 vec2 coord=(uv-.5)*vec2(1./SCREEN_PIXEL_SIZE.x,1./SCREEN_PIXEL_SIZE.y);
 float fit=max(1.,max(1./SCREEN_PIXEL_SIZE.x/1440.,1./SCREEN_PIXEL_SIZE.y/810.));
 vec2 scene=coord/fit/vec2(1360.,680.)+vec2(.398,.525);
 scene=(scene-.5)*(.99+.009*sin(.21*t))+.5+cursor*vec2(.006,.004)+vec2(.004*sin(.19*t),.003*cos(.29*t));
 vec2 suv=clamp(scene,vec2(0.),vec2(1.));
 vec3 art=texture(poster,suv).rgb;
 vec3 surface=texture(steel,uv*vec2(1.36,.79)).rgb;
 float glow=pow(max(0.,sin(t*.545-.5)),72.);
 float pulse=glow*(.12+.09*sin(t*18.));
 float sky=1.-smoothstep(.0,.71,uv.y);
 art+=vec3(.77,.88,1.)*sky*pulse;

 float fog=texture(steel,uv*vec2(.57,1.2)-vec2(t*.029,.0)).r;
 art+=vec3(.43,.54,.61)*smoothstep(.40,.78,fog)*.19*smoothstep(.35,.91,uv.y);
 float drops=rain(uv,35.,t)+rain(uv*1.56+vec2(.31,.0),48.,t*1.41)*.69;
 art+=drops*vec3(.38,.44,.47)*motion;
 float lamp=exp(-1100.*dot(scene-vec2(.89,.122),scene-vec2(.89,.122)));
 art+=lamp*vec3(.15,.062,.01)*(.69+.31*cos(t*6.2));
 float edge=1.-smoothstep(.80,1.,scene.y);
 float dark=smoothstep(.084,.425,uv.x)*smoothstep(.0,.117,scene.y)*edge;
 float l=1.-smoothstep(.24,.58,distance(scene,vec2(mix(.24,.84,faction),.36)));
 art*=.74+.30*l;
 vec3 metal=vec3(.028,.039,.041)+surface*vec3(.086,.097,.103);
 vec3 rgb=mix(metal,art,dark);
 rgb*=1.-smoothstep(.68,1.,uv.y)*.55;
 rgb*=1.-page_shade*.74;
 rgb+=(hash(FRAGCOORD.xy+floor(t*12.))-.5)*.023;
 COLOR=vec4(rgb,1.);
}
