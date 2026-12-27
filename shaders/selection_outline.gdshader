shader_type outline;

uniform bool selected : hint_color = vec3(1.0, 0.84, 0.0);

void fragment() {
	if (selected) {
		vec3 offset = NORMAL * 0.02;
		vec3 displaced_position = VERTEX + offset;
		gl_Position = projection_matrix * modelview_matrix * vec4(displaced_position, 1.0);
	} else {
		// let the base shader handle normal rendering
	}
}