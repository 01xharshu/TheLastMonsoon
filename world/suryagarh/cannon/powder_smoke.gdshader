shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), u.x),
		mix(hash(cell + vec2(0,1)), hash(cell + vec2(1,1)), u.x), u.y);
}
void vertex() {
	// Camera-facing geometry only; particle travel remains in world space.
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	facing[0].xyz *= length(MODEL_MATRIX[0].xyz);
	facing[1].xyz *= length(MODEL_MATRIX[1].xyz);
	facing[2].xyz *= length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float turbulence = noise(UV * 5.0) * .65 + noise(UV * 11.0) * .35;
	float edge = 1.0 - smoothstep(.15, 1.0, length(p) + (turbulence - .5) * .25);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * edge * edge * (.5 + turbulence * .5);
}
