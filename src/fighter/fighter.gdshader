shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float hue_shift : hint_range(0.0, 1.0) = 0.0;

// Nasconde cio' che sta sotto i piedi: serve a chi si immerge nel terreno.
uniform bool clip_below_feet = false;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	if (clip_below_feet && local_y > 0.0) {
		discard;
	}
	vec3 axis = vec3(0.57735);
	float angle = hue_shift * TAU;
	vec3 c = COLOR.rgb;
	vec3 rotated = c * cos(angle) + cross(axis, c) * sin(angle) + axis * dot(axis, c) * (1.0 - cos(angle));
	COLOR.rgb = mix(clamp(rotated, 0.0, 1.0), vec3(1.0), flash);
}
