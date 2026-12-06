shader_type spatial;
render_mode cull_disabled;
varying vec4 leaf_color;
void vertex(){leaf_color=COLOR;float phase=dot(MODEL_MATRIX[3].xyz,vec3(.37,.21,.41));VERTEX.y+=sin(TIME*1.4+phase)*.006*clamp(1.-UV.y,0.,1.);}
void fragment(){
 float centre=abs(UV.x-.5);
 float midrib=1.-smoothstep(.006,.018,centre);
 float lateral=abs(fract(UV.y*8.+centre*5.)-.5);
 float veins=(1.-smoothstep(.018,.045,lateral))*(1.-smoothstep(.36,.49,centre));
 float mottling=.96+.04*sin(UV.x*83.+sin(UV.y*71.));
 ALBEDO=leaf_color.rgb*mottling+vec3(.055,.065,.012)*max(midrib,veins*.45);
 ROUGHNESS=.72;
 BACKLIGHT=leaf_color.rgb*.18;
 NORMAL=FRONT_FACING?NORMAL:-NORMAL;
}
