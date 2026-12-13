shader_type canvas_item;
render_mode unshaded;

// Wasser als weiche Dichtefläche über die Partikel (Idee aus der Codex-Version in game/).
// Jedes Partikel trägt einen glatten Kern bei; wo die Summe die Schwelle überschreitet,
// ist Wasser. Eine schmale helle Kante folgt derselben Kontur.
const int MAX_SAMPLES = 64;
uniform vec2 samples[64];
uniform int count = 0;
uniform float kernel_radius = 13.0;
uniform float threshold = 0.42;
uniform vec4 water : source_color = vec4(0.557, 0.792, 0.878, 1.0);
uniform vec4 surface : source_color = vec4(0.74, 0.88, 0.93, 1.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float density = 0.0;
	for (int i = 0; i < MAX_SAMPLES; i++) {
		if (i >= count) {
			break;
		}
		vec2 d = (local_pos - samples[i]) / kernel_radius;
		float w = max(0.0, 1.0 - dot(d, d));
		density += w * w * w;
	}
	float edge = max(0.01, 0.5 * fwidth(density));
	float coverage = smoothstep(threshold - edge, threshold + edge, density);
	vec4 liquid = mix(surface, water, smoothstep(threshold + 0.05, threshold + 0.45, density));
	COLOR = vec4(liquid.rgb, liquid.a * coverage);
}
