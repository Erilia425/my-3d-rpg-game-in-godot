# Recorded audio

This folder ships **generated placeholders**, not live recordings. They were made
with the project's own synthesis tools and copied here so `AudioLibrary` exercises
the real "recorded file wins" path. Replace any file with a genuine recording of
the same name and the game uses it with no code change.

- `bow_draw.wav`, `bow_release.wav`, `crossbow_release.wav`, `spore_release.wav`
- `arrow_impact.wav`, `bolt_impact.wav`, `spore_impact.wav`
- `sword_swing.wav`, `melee_hit.wav`, `enemy_hurt.wav`, `enemy_death.wav`
- `rain_layer.wav`, `wind_gust.wav`

`AudioLibrary.resolve()` checks this folder first and falls back to the shipped
synthesised stream, so replacing a file is enough. Keep real recordings mono,
22050 Hz or better, and trim silence at the ends.
