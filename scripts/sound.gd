class_name Synth
extends AudioStreamPlayer

var bank := {}
func _ready():
	max_polyphony = 4
	for notes in [[520,780],[195,130],[150,105],[523,659,784,1047],[392,494,587],[330,294,220,165],[660,880,990,1320]]:
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var samples := PackedByteArray()
		var n := 1200 if notes.size()<4 else 2200
		samples.resize(notes.size()*n*2)
		for i in samples.size()/2:
			var t := float(i%n)/n
			var env := minf(1,t*20)*(1-t)*(1-t)
			samples.encode_s16(i*2,int(5400*env*sin(TAU*notes[i/n]*i/22050.0)))
		wave.data = samples
		bank[bank.size()] = wave

func cue(id: int):
	stream = bank[id]
	play()
