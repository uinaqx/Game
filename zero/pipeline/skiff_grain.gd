## Editor only. This keeps optional Noise classes out of the Web template.
## godot --headless --path game --script ../pipeline/skiff_grain.gd
extends SceneTree

func _initialize()->void:
	# A single tiny periodic tile is shared by all world and water surfaces.
	var noise:=FastNoiseLite.new()
	noise.fractal_octaves=3
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX
	var dim:=128
	var channels:=[]
	for j in 3:
		noise.frequency=[.371,.147,.085][j]
		noise.seed=81371+941*j
		channels.append(noise.get_seamless_image(dim,dim,false,false,.22).get_data())
	var pixels:=PackedByteArray()
	pixels.resize(dim*dim*3)
	for i in dim*dim:
		for k in 3:pixels[3*i+k]=channels[k][i]
	var tile:=Image.create_from_data(dim,dim,false,Image.FORMAT_RGB8,pixels)
	var result:=tile.save_png("res://crossing/skiff_grain.png")
	quit(0 if result==OK else 1)
