shader_type canvas_item;
render_mode unshaded;

// Ein Eintrag pro Massensample aus WaterModel (6 Spalten × 4 Reihen).
uniform vec2 samples[24];
uniform vec2 half_size;
uniform float kernel_radius;
uniform vec4 glass : source_color = vec4(1.0, 0.992, 0.973, 1.0);
uniform vec4 water : source_color = vec4(0.557, 0.792, 0.878, 1.0);
uniform vec4 surface : source_color = vec4(0.715, 0.865, 0.910, 1.0);

varying vec2 bottle_position;

void vertex() {
	bottle_position = VERTEX;
}

void fragment() {
	float density = 0.0;
	for (int i = 0; i < samples.length(); i++) {
		vec2 delta = (bottle_position - samples[i]) / kernel_radius;
		float weight = max(0.0, 1.0 - dot(delta, delta));
		density += weight * weight * weight;
	}

	// Benachbarte Samples bilden eine Fläche. Die schmale helle Kante folgt
	// derselben Dichtekontur und bewegt sich beim Kippen und Aufprall mit.
	float edge = max(0.01, 0.5 * fwidth(density));
	float coverage = smoothstep(0.70 - edge, 0.70 + edge, density);
	vec2 wall = half_size - abs(bottle_position);
	float wall_distance = min(wall.x, wall.y);
	float wall_edge = max(0.01, 0.5 * fwidth(wall_distance));
	coverage *= smoothstep(-wall_edge, wall_edge, wall_distance);
	vec4 liquid = mix(surface, water, smoothstep(0.75, 1.18, density));
	COLOR = mix(glass, liquid, coverage);
}
