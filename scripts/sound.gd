class_name Synth
extends Node

const RATE := 22050
# Pitch sequence, onset spacing, decay, pitch sweep, transient noise.
const PATCHES := [
	[[460,810],0.032,0.115,-0.23,0.02],
	[[112,285],0.008,0.140,1.20,0.20],
	[[220,146],0.065,0.125,0.16,0.04],
	[[392,587,784,1175],0.037,0.26,0.02,0.32],
	[[392,494,659],0.044,0.16,-0.05,0.03],
	[[330,294,220,147],0.115,0.28,0.06,0.03],
	[[523,659,784,1047,1568],0.082,0.35,-0.01,0.01],
	[[196,392,587,784,988,1175,1568],0.034,0.36,0.02,0.55],
	[[784],0.0,0.24,-0.05,0.13],
	[[659,988],0.065,0.26,-0.06,0.15],
	[[98,392,784,1047],0.043,0.39,0.45,0.48],
	[[587,880,1175,1760],0.035,0.28,0.02,0.18],
	[[740,740],0.084,0.098,0.0,0.01],
	[[440,330,247],0.071,0.22,0.01,0.0]
]
var voices: Array[AudioStreamPlayer]

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 702
	for patch in PATCHES:
		var notes: Array = patch[0]
		var spacing: float = patch[1]
		var duration: float = patch[2]
		var mix := PackedFloat32Array()
		mix.resize(1+int(RATE*(duration+spacing*(notes.size()-1))))
		for n in notes.size():
			var phase := 0.0
			for i in int(duration*RATE):
				var t := float(i)/RATE
				var env := minf(1,t*400)*pow(1-t/duration,3)
				phase += TAU*notes[n]*(1+patch[3]*exp(-55*t))/RATE
				var tone := sin(phase)+0.26*sin(2.005*phase)+0.10*sin(3*phase)
				if n == 0: tone += patch[4]*rng.randf_range(-1,1)*exp(-45*t)
				mix[int(n*spacing*RATE)+i] += env*tone
		var samples := PackedByteArray()
		samples.resize(mix.size()*2)
		for i in mix.size():
			samples.encode_s16(i*2,int(8200*tanh(mix[i])))
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = RATE
		wave.data = samples
		var voice := AudioStreamPlayer.new()
		voice.stream = wave
		add_child(voice)
		voices.append(voice)

func cue(id: int):
	voices[id].play()

func stop():
	for voice in voices: voice.stop()
