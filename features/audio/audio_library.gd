class_name AudioLibrary
extends RefCounted
## Prefers a recorded clip over the synthesised one.
##
## Drop a WAV at `assets/audio/recorded/<name>.wav` and the game uses it; if the
## file is absent, the shipped synthesised stream is returned. No code change is
## needed to swap audio later.

const RECORDED_DIR := "res://assets/audio/recorded/"


static func resolve(name: String, fallback: AudioStream) -> AudioStream:
	var path := RECORDED_DIR + name + ".wav"
	if ResourceLoader.exists(path):
		var recorded := load(path) as AudioStream
		if recorded != null:
			return recorded
	return fallback
