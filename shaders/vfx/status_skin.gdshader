shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
instance uniform float st_mode = 0.0;
instance uniform vec4 st_a : source_color;
instance uniform vec4 st_b : source_color;
instance uniform float st_tick_mode = 0.0;
instance uniform float st_pulse = 0.0;
instance uniform vec4 st_tick : source_color;
instance uniform float st_h = 0.45;
instance uniform float st_seed = 0.0;
instance uniform float st_y0 = 0.0;
uniform float st_time = 0.0;
varying vec3 cell;
void vertex(){
	cell = (VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz))+vec3(0.,st_y0,0.))/max(st_h,0.01);
}
void fragment(){
	vec3 p = floor(cell*18.)/18.;
	float phase = st_time+st_seed;
	float sign_y = st_mode==3. || st_mode==5. ? -1. : 1.;
	float step_x = abs(fract((p.x+p.z)*3.)-0.5);
	float line = fract(p.y*1.8+step_x*0.5-phase*sign_y*0.83);
	if(st_mode==4.) line=fract(p.x*2.+abs(fract(p.y*3.)-0.5)-floor(phase*7.)*0.2);
	if(st_mode==6.) line=fract(p.y*3.+p.x+p.z);
	if(st_mode==2.) line=fract(p.x*4.+p.z*5.+floor(p.y*6.-phase)*0.31);
	if(st_mode==3.) line=fract(p.y*2.+0.125*sin(8.*p.x+phase*3.)+phase*0.8);
	if(st_mode==5.) line=fract(p.y*1.5+floor(p.x*9.)*0.37+phase);
	if(st_mode==7.) line=fract((p.x+p.z)*3.-p.y*1.5+phase);
	if(st_mode==8.) line=fract((abs(p.x)+abs(p.z)+abs(p.y-0.54))*3.-phase*0.57);
	if(st_mode==9.) line=fract(p.y*3.+floor(phase*6.)*0.5);
	float edge=step(0.73,line);
	float flare=step(0.84,line);
	float pulse=st_pulse*step(0.5,st_tick_mode);
	ALBEDO=mix(mix(st_a.rgb,st_b.rgb,flare),st_tick.rgb,pulse);
	ALPHA=step(0.5,st_mode)*min(0.91,0.14+0.65*edge+pulse*0.57);
}
