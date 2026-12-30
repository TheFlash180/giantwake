extends SceneTree
## writes the licence file that goes with the game: ours, the fonts', the engine's
func _init() -> void:
	var o := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	o.store_string("GIANTWAKE\nMade by TheFlash180, with Claude.\n\nTrees, stones and textures: Poly Haven (polyhaven.com), CC0.\nInstrument sounds in the music: FluidR3 GM by Frank Wen, MIT licence.\nRecordings of knocks, steps and machines: Adam_N, adcbicycle, Aegersum, Anthousai, AslakHostaker, bretbernhoft, brunchik, carroll27, celadon_noise, ChemiCatz, eardeer, GiocoSound, KieranKeegan, ldezem, leonelmail, Locopomo, mickyman5000, monte32, Moo_Wonders, mrmccormack, niamhd00145229, RutgerMuller, suzenako, totalcult, worthahep88 (freesound.org), CC0, by way of FSD50K by Fonseca et al., Universitat Pompeu Fabra (zenodo.org/records/4060432), CC BY 4.0 (creativecommons.org/licenses/by/4.0). Cut, changed and mixed for this game.\nAll other sounds, models and words were made for this game.\n\n")
	for f in DirAccess.get_files_at("res://assets/fonts"): if f.ends_with(".txt"): o.store_string("=== Font licence: %s ===\n%s\n\n" % [f, FileAccess.get_file_as_string("res://assets/fonts/" + f)])
	o.store_string("=== Godot Engine ===\n" + Engine.get_license_text() + "\n\n=== Parts of the engine by others ===\n")
	for c in Engine.get_copyright_info():
		o.store_string("\n" + c.name + "\n"); for p in c.parts: o.store_string("  " + "\n  ".join(p.copyright) + "\n  Licence: " + p.license + "\n")
	var l := Engine.get_license_info(); for k in l: o.store_string("\n--- %s ---\n%s\n" % [k, l[k]])
	quit()
