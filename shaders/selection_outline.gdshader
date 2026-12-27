shader_type outline;

/// Uniform colour of the outline when the unit is selected.
uniform vec3 outline_color : hint_color = vec3(1.0, 0.84, 0.0); // gold

uniform bool selected = false;

void fragment() {
	if (selected) {
		// Use the outline colour rather than a hard‑coded value.
		vec3 offset = NORMAL * 0.02;
		vec3 displaced_position = VERTEX + offset;
		gl_Position = projection_matrix * modelview_matrix * vec4(displaced_position, 1.0);
		// Optional: tint the outline by the colour (Godot outline shaders automatically modulate)
	} else {
		// let the base shader handle normal rendering
	}
}