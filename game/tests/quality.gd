extends "res://tests/base.gd"
## What the automatic quality makes of cards, screens and slow pictures
func run() -> void:
	var own := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU; var big := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU; var bad := []
	for q in [[own, "AMD Custom GPU 0405 (RADV VANGOGH)", 0], [own, "Intel(R) UHD Graphics 620", 0], [own, "Intel(R) Iris(R) Xe Graphics", 0], [own, "Intel(R) Arc(TM) Graphics", 1], [own, "AMD Radeon(TM) 780M", 1], [own, "AMD Radeon(TM) Graphics", 0],
			[big, "NVIDIA GeForce RTX 3060", 2], [big, "NVIDIA GeForce RTX 3050 Laptop GPU", 1], [big, "NVIDIA GeForce RTX 4050 Laptop GPU", 2], [big, "NVIDIA GeForce RTX 2070 SUPER", 2], [big, "NVIDIA GeForce RTX 3090", 3], [big, "NVIDIA GeForce RTX 4080", 3], [big, "NVIDIA GeForce RTX 5090", 3], [big, "NVIDIA RTX A2000", 2],
			[big, "NVIDIA GeForce GTX 1060 6GB", 1], [big, "NVIDIA GeForce GTX 1650", 1], [big, "NVIDIA GeForce GTX 970", 1], [big, "NVIDIA GeForce GTX 660", 0], [big, "NVIDIA GeForce GT 1030", 0], [big, "NVIDIA GeForce MX450", 1], [big, "NVIDIA GeForce 940MX", 0],
			[big, "AMD Radeon RX 580", 1], [big, "Radeon RX 5500 XT", 1], [big, "AMD Radeon RX 5700 XT", 2], [big, "AMD Radeon RX 6400", 1], [big, "AMD Radeon RX 6700 XT", 2], [big, "AMD Radeon RX 7600", 2], [big, "AMD Radeon RX 7900 XTX", 3], [big, "AMD Radeon RX 9060 XT", 2], [big, "AMD Radeon RX 9070 XT", 3],
			[big, "Intel(R) Arc(TM) A380 Graphics", 1], [big, "Intel(R) Arc(TM) B580 Graphics", 2], [RenderingDevice.DEVICE_TYPE_CPU, "llvmpipe", 0]]:
		var l := Gfx.level_for(q[0], q[1]); if l != q[2]: bad.append("%s: %s" % [q[1], Gfx.NAMES[l]])
	check(bad.is_empty(), "every card begins where it should " + ", ".join(bad))
	var full := Vector2(1920, 1080); var deck := Vector2(1280, 800); var k4 := Vector2(3840, 2160)
	check(absf(Gfx.share(0, full) - .67) < .01 and Gfx.share(2, full) == 1.0, "a full HD screen as it always was"); check(Gfx.share(0, deck) > .9 and Gfx.share(1, deck) == 1.0, "a Steam Deck stays sharp: %.2f" % Gfx.share(0, deck)); check(Gfx.share(2, Vector2(2560, 1440)) == 1.0 and absf(Gfx.share(2, k4) - .67) < .02 and Gfx.share(3, k4) == 1.0, "a 4K screen is not four times the work: %.2f" % Gfx.share(2, k4))
	var g: Gfx = m.gfx; g.set_quality(-1)
	g.level = 2; g.top = 3; g.auto_scale = 1.0; g.gpu = 30.0; g.cpu = 3.0; for i in 400: g.judge(16.6, .05)
	check(g.level == 0 and g.auto_scale < .8, "a slow card gets less and less to do (%d, %.2f)" % [g.level, g.auto_scale])
	g.gpu = 4.0; for i in 4000: g.judge(16.6, .05)
	check(g.level == 0 and g.auto_scale == 1.0, "given room, it is sharp again, and doesn't go back to what was too much")
	g.top = 3; for i in 4000: g.judge(16.6, .05)
	check(g.level == 2, "a card that was guessed too low goes up"); g.gpu = 14.0; for i in 4000: g.judge(16.6, .05)
	check(g.level == 2 and g.auto_scale == 1.0, "one that keeps up is left alone")
	g.gpu = 5.0; g.cpu = 16.0; for i in 100: g.judge(16.6, .05)
	check(g.level < 2 and g.auto_scale == 1.0, "when it is the drawing orders that are too many, there is less to draw, not fewer dots")
