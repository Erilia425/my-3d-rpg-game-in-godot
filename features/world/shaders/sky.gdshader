shader_type sky;
// Without this, the town's scene fog washes the sky to a flat pale grey: the
// sky is infinitely far away, so fog applies at full strength to every pixel.
render_mode disable_fog;

// The Hollow's sky: a CC0 panorama plus original sun, irregular moon, shifting
// stars and five planets. There is no procedural cloud layer - value-noise
// clouds read as hard polygons on a full-screen sky and cost frame rate. The
// photographs already carry their own soft cloud/haze detail.

uniform sampler2D panorama : source_color;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float day = 1.0;
uniform float hour = 8.0;
// 0 clear, higher when mist or a fog surge hides the sky.
uniform float obscurity : hint_range(0.0, 1.0, 0.01) = 0.0;
// The Ledger's imbalance, used for Ebonlight's erratic flashes.
uniform float imbalance : hint_range(0.0, 1.0, 0.01) = 0.0;
// Godot rebuilds the sky radiance cubemap every frame if a shader uses TIME.
// The node advances this at 2 Hz instead, so the cubemap only updates twice a second.
uniform float anim_time = 0.0;

// TAU and PI are built-in sky shader constants.


float _hash11(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}


float _hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float _disc(vec3 dir, vec3 centre, float radius) {
	return 1.0 - smoothstep(radius * 0.78, radius, distance(dir, centre));
}


float _halo(vec3 dir, vec3 centre, float radius, float power) {
	return pow(clamp(1.0 - distance(dir, centre) / (radius * 4.0), 0.0, 1.0), power);
}


vec3 _direction(float azimuth, float elevation) {
	return normalize(vec3(
		cos(azimuth) * cos(elevation),
		sin(elevation),
		sin(azimuth) * cos(elevation)
	));
}


// One planet: a disc, a soft halo and optionally a thin ring of spectral dust.
void _planet(
	vec3 dir, vec3 centre, float radius, vec3 body_colour,
	float ring_width, float pulse, float visibility, inout vec3 out_colour
) {
	float d = distance(dir, centre);
	// Most pixels are nowhere near a planet. Skip the halo and ring maths there.
	if (d > radius * 4.0) {
		return;
	}
	float disc = 1.0 - smoothstep(radius * 0.8, radius, d);
	float halo = pow(clamp(1.0 - d / (radius * 3.5), 0.0, 1.0), 2.5);
	out_colour += body_colour * (disc * 1.3 + halo * 0.28) * pulse * visibility;
	if (ring_width > 0.0) {
		float band = (d - radius * 1.9) / (radius * ring_width);
		float ring = exp(-band * band);
		out_colour += vec3(0.65, 0.75, 0.82) * ring * 0.32 * visibility;
	}
}


void sky() {
	vec3 base = texture(panorama, SKY_COORDS).rgb;
	// The pure-sky HDRIs contain an overexposed sun. Reinhard compression keeps
	// the blue sky and shrinks that glare to a soft halo instead of a white wall.
	base = min(base / (1.0 + base * 3.0) * 1.8, vec3(1.0));

	// The radiance cubemap is only used for soft image-based lighting. Planets,
	// stars and the sun disc do not belong there, and drawing them on six faces
	// is what cost the frame rate. The visible sky below still gets all of them.
	if (AT_CUBEMAP_PASS) {
		COLOR = base * tint.rgb;
	} else {
		vec3 colour = base;

		float day_vis = smoothstep(5.0, 6.5, hour) * (1.0 - smoothstep(18.5, 20.0, hour));
		float night = 1.0 - day_vis;
		float hidden = 1.0 - obscurity * 0.85;
		float above = clamp(EYEDIR.y * 1.6, 0.0, 1.0);

		// Stars jitter with the day number, so constellations drift overnight.
		// No point doing the hash on daylight or below-horizon pixels.
		if (night > 0.01 && above > 0.01) {
			vec2 star_uv = vec2(
				atan(EYEDIR.z, EYEDIR.x) / TAU + 0.5,
				acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI
			);
			vec2 star_cell = floor(star_uv * vec2(160.0, 80.0));
			float star_seed = _hash21(star_cell + vec2(floor(day) * 0.37, floor(day) * 0.11));
			float star = step(0.992, star_seed) * (0.55 + 0.45 * sin(anim_time * 2.0 + star_seed * 24.0));
			colour += vec3(0.80, 0.86, 0.95) * star * night * hidden * above;
		}

		// The Sun: a warm disc that follows the daylight hours.
		if (day_vis > 0.01) {
			float sun_angle = clamp((hour - 6.0) / 13.0, 0.0, 1.0) * PI;
			vec3 sun_dir = normalize(vec3(cos(sun_angle) * 0.82, sin(sun_angle) * 1.02, -0.42));
			colour += vec3(1.0, 0.84, 0.58) * (
				_disc(EYEDIR, sun_dir, 0.022) * 1.5 + _halo(EYEDIR, sun_dir, 0.022, 2.2) * 0.32
			) * day_vis;
		}

		// The Moon: irregular by design - double, pale green or shadowed.
		float phase = fract(day / 29.5);
		vec3 moon_dir = _direction(phase * TAU - PI, 0.35 + sin(phase * TAU) * 0.22);
		float moon_vis = night * clamp(EYEDIR.y + 0.05, 0.0, 1.0) * hidden;
		float moon_disc = _disc(EYEDIR, moon_dir, 0.026) * moon_vis;
		colour += vec3(0.86, 0.90, 1.0) * moon_disc * 1.2;
		float moon_mark = mod(floor(day), 6.0);
		if (abs(moon_mark - 3.0) < 0.5) {
			vec3 twin = normalize(moon_dir + vec3(0.055, 0.01, 0.0));
			colour += vec3(0.72, 0.92, 0.82) * _disc(EYEDIR, twin, 0.017) * moon_vis;
		}
		if (moon_mark > 4.5) {
			colour = mix(colour, colour * vec3(0.76, 1.06, 0.80), moon_disc * 0.7);
		}

		// Planets. Slower orbits mean their positions change over in-game days.
		float planet_vis = mix(0.40, 1.0, night) * hidden;

		float vermis_orbit = day / 11.0;
		vec3 vermis = _direction(0.4 + vermis_orbit * TAU, 0.45 + sin(vermis_orbit * TAU) * 0.12);
		_planet(
			EYEDIR, vermis, 0.020, vec3(1.0, 0.34, 0.16), 0.0,
			0.86 + 0.22 * sin(anim_time * 2.1), planet_vis, colour
		);

		float glissen_orbit = day / 17.0;
		vec3 glissen = _direction(2.2 + glissen_orbit * TAU, 0.55 + sin(glissen_orbit * TAU) * 0.1);
		_planet(EYEDIR, glissen, 0.017, vec3(1.0, 0.93, 0.70), 0.0, 1.0, planet_vis, colour);
		// The "bees" Fern sometimes sees circling Glissen.
		if (distance(EYEDIR, glissen) < 0.10) {
			for (int i = 0; i < 3; i++) {
				float a = anim_time * 0.7 + float(i) * 2.1;
				vec3 bee = normalize(glissen + vec3(cos(a) * 0.055, sin(a * 1.3) * 0.03, sin(a) * 0.055));
				colour += vec3(1.0, 0.80, 0.30) * _disc(EYEDIR, bee, 0.006) * planet_vis * 0.8;
			}
		}

		float shroud_orbit = day / 33.0;
		vec3 shroud = _direction(4.0 + shroud_orbit * TAU, 0.40 + sin(shroud_orbit * TAU) * 0.1);
		_planet(EYEDIR, shroud, 0.032, vec3(0.55, 0.66, 0.78), 0.55, 1.0, planet_vis, colour);

		float ebon_orbit = day / 51.0;
		vec3 ebon = _direction(5.3 + ebon_orbit * TAU, 0.32 + sin(ebon_orbit * TAU) * 0.08);
		float flash = 0.18 + 0.82 * step(0.78 - imbalance * 0.2, _hash11(floor(anim_time * 2.5) + day));
		_planet(
			EYEDIR, ebon, 0.022, vec3(0.52, 0.54, 0.64), 0.40,
			flash, planet_vis * (1.0 - obscurity), colour
		);

		// The Fallow Twin only shows low at dawn and dusk.
		float twilight = max(
			exp(-pow((hour - 6.5) / 1.6, 2.0)),
			exp(-pow((hour - 18.5) / 1.6, 2.0))
		);
		vec3 fallow = _direction(hour < 12.0 ? -0.25 : PI + 0.25, 0.10);
		_planet(
			EYEDIR, fallow, 0.012, vec3(0.80, 0.86, 0.92), 0.0,
			1.0, twilight * hidden, colour
		);

		COLOR = colour * tint.rgb;
	}
}
