app [size, init, update!, pixel] { pf: platform "../platform/main.roc" }

import pf.Fb

size = || { width: 1280, height: 720 }

init = || ({ ms: 0, t: 0, mouse: { x: 0, y: 0, down: Bool.False }, x: 640.0, y: 360.0 }, [])

axis! = |pos, neg| (if (Fb.key!(pos)) 1.0 else 0.0) - (if (Fb.key!(neg)) 1.0 else 0.0)

update! = |s, dots| {
	now = Fb.time!()
	step = 0.4 * (now - s.ms).to_f32()
	mouse = Fb.mouse!()
	(
		{
			ms: now,
			t: (now * 60 // 1000).to_u32_wrap(),
			mouse: mouse,
			x: s.x + step * axis!(19, 20),
			y: s.y + step * axis!(18, 17),
		},
		if (mouse.down and !s.mouse.down) dots.append({ x: mouse.x, y: mouse.y }) else dots,
	)
}

on_dot = |dots, x, y| {
	var $hit = Bool.False
	var $i = 0
	while $i < dots.len() {
		match dots.get($i) {
			Ok(d) => if (x - d.x).abs() < 6 and (y - d.y).abs() < 6 {
				$hit = Bool.True
			}
			Err(_) => {}
		}
		$i = $i + 1
	}
	$hit
}

pixel = |s, dots, x, y, _width, _height| {
	dx = x.to_f32() - s.x
	dy = y.to_f32() - s.y
	if (x - s.mouse.x).abs() < 8 and (y - s.mouse.y).abs() < 8 {
		if (s.mouse.down) 0xFF4040 else 0xFFFFFF
	} else if dx * dx + dy * dy < 40.0 * 40.0 {
		0xFFFF00
	} else if on_dot(dots, x, y) {
		0x40FF40
	} else {
		(x.to_u32_wrap() + s.t) % 256 * 0x10000 + (y.to_u32_wrap() + s.t * 2) % 256 * 0x100 + 128
	}
}
