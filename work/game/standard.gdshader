shader_type spatial;
render_mode cull_disabled;
uniform vec3 fabric : source_color = vec3(1.0,.61,.11);
void vertex() {
 float u=UV.x;
 VERTEX.z+=u*(.17*sin(TIME*4.5-u*7.)+.06*sin(TIME*8.-u*12.+UV.y*3.));
 VERTEX.y+=u*(.056*sin(TIME*5.-u*7.)-.12*u);
}
void fragment() {
 vec2 p=UV-vec2(.45,.5);
 float edge=min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y));
 float ink=step(abs(abs(p.x)*1.28+abs(p.y)-.25),.053);
 ink=max(ink,1.-step(.037,edge));
 float fold=.83+.17*cos(TIME*4.5-UV.x*7.);
 ALBEDO=mix(fabric,vec3(.034,.045,.04),ink)*fold;
 ROUGHNESS=.89;
 EMISSION=ALBEDO*.12;
}
