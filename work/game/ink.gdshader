shader_type canvas_item;
uniform sampler2D scuff : source_color, repeat_enable;
void fragment(){
 float v=texture(scuff,FRAGCOORD.xy*.00165).r;
 float a=texture(scuff,FRAGCOORD.xy*.0071).b;
 COLOR.rgb*=.88+.19*v+.10*a;
 COLOR.a*=.14+.86*smoothstep(.16,.29,v*.46+a*.54);
}
