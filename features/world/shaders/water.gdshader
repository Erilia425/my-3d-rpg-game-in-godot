shader_type spatial;
// The Hollow's water: rivers, lakes and the ocean shelf.
//
// The realm's ground is one solid slab, so a river has no physical channel to
// measure. Depth is therefore two things: the real screen-space gap between the
// surface and the ground behind it, and a width profile on ribbons (dark in the
// middle, pale at the banks). Waves are three crossing sine trains, so nothing
// is sampled from a recording or an outside texture.

render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec4 shallow_color : source_color = vec4(0.22, 0.52, 0.58, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.16, 0.24, 1.0);
uniform vec4 foam_color : source_color = vec4(0.78, 0.90, 0.92, 1.0);
uniform float flow_speed : hint_range(0.0, 2.0, 0.01) = 0.35;
uniform float wave_scale : hint_range(0.1, 8.0, 0.1) = 1.6;
uniform float reflection_strength : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float refraction_strength : hint_range(0.0, 0.1, 0.001) = 0.012;
// 1 on a ribbon (banks at UV edges), 0 on a lake or the ocean.
uniform float band_depth : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float base_alpha : hint_range(0.0, 1.0, 0.01) = 0.82;
// Staggers neighbouring stretches so they do not ripple in lockstep.
uniform float time_offset = 0.0;

// The active sky HDRI. `SkyDirectorNode` supplies it, so a reflected sky
// changes with day, night, rain and fog just like the visible one.
uniform sampler2D sky_texture;
uniform vec4 sky_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float use_sky = 0.0;

varying vec3 v_world;


void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


float _hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


void fragment() {
	float t = TIME * flow_speed + time_offset;
	vec2 p = v_world.xz * wave_scale;

	// Three crossing wave trains make both the normal and the moving glints.
	float w1 = sin(p.x * 1.7 + t * 1.3) * cos(p.y * 1.1 - t * 0.9);
	float w2 = sin((p.x + p.y) * 2.3 - t * 1.7);
	float w3 = sin(p.y * 3.1 + t * 2.2) * cos(p.x * 0.7 + t * 0.6);
	vec2 slope = vec2(
		cos(p.x * 1.7 + t * 1.3) * 0.60 + cos((p.x + p.y) * 2.3 - t * 1.7) * 0.46,
		-sin(p.y * 3.1 + t * 2.2) * 0.37 - sin(p.x * 1.7 + t * 1.3) * 0.39
	) * 0.08;
	vec3 normal = normalize(vec3(-slope.x, 1.0, -slope.y));

	// Real depth: the opaque ground behind this pixel minus the water surface.
	float raw_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	vec3 behind_view = behind.xyz / behind.w;
	float gap = clamp(-behind_view.z - (-VERTEX.z), 0.0, 4.0);

	// A ribbon's UV.x runs 0..1 across its width, so the centre reads deeper.
	float centre = 1.0 - abs(UV.x * 2.0 - 1.0);
	float depth_mix = clamp(gap * 0.35 + centre * band_depth * 0.75, 0.0, 1.0);
	vec3 body = mix(shallow_color.rgb, deep_color.rgb, depth_mix);

	// Refraction: the bed, bent by the moving surface.
	vec2 distort = slope * refraction_strength * 12.0
		+ vec2(w1, w2) * refraction_strength * 0.3;
	vec2 refracted_uv = clamp(SCREEN_UV + distort, vec2(0.001), vec2(0.999));
	vec3 refracted = textureLod(screen_texture, refracted_uv, 0.0).rgb;
	// The body dominates: otherwise the ground's tile pattern reads as water.
	vec3 colour = mix(refracted, body, clamp(0.62 + depth_mix * 0.38, 0.0, 1.0));

	// Reflection: sample what sits above the surface, weighted by viewing angle.
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world);
	float fresnel = pow(1.0 - clamp(dot(normal, view_dir), 0.0, 1.0), 3.0);
	vec2 reflected_uv = clamp(
		SCREEN_UV + vec2(distort.x * 1.5, 0.06 + w3 * 0.006),
		vec2(0.001), vec2(0.999)
	);
	vec3 reflected = textureLod(screen_texture, reflected_uv, 0.0).rgb;
	if (use_sky > 0.5) {
		// Reflect the real sky panorama along the wave normal. The equirect UV
		// matches the HDRI used by the visible sky, so both change together.
		vec3 direction = reflect(-view_dir, normal);
		vec2 sky_uv = vec2(
			atan(direction.z, direction.x) / 6.2831853 + 0.5,
			acos(clamp(direction.y, -1.0, 1.0)) / 3.1415927
		);
		reflected = texture(sky_texture, sky_uv).rgb * sky_tint.rgb;
	} else {
		// Fallback for scenes with no SkyDirectorNode: a pale sky hint.
		reflected = mix(reflected, vec3(0.70, 0.80, 0.86), 0.30);
	}
	colour = mix(colour, reflected, clamp(fresnel * reflection_strength, 0.0, 0.8));

	// Glints and animated foam on the shallow banks.
	float sparkle = pow(w3 * 0.5 + 0.5, 10.0) * 0.20;
	colour += vec3(sparkle);
	float edge = clamp(1.0 - centre, 0.0, 1.0);
	float flecks = _hash(floor(p * 2.0 + vec2(t * 0.6, -t * 0.4)));
	float foam = smoothstep(0.55, 0.95, edge * (0.6 + flecks * 0.6)) * band_depth;
	colour = mix(colour, foam_color.rgb, foam * 0.6);

	ALBEDO = colour;
	ALPHA = clamp(base_alpha - foam * 0.15, 0.0, 1.0);
}
