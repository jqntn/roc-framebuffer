app [size, init, update!, pixel] { pf: platform "../platform/main.roc" }

import pf.Fb

size = || { width: 1280, height: 720 }

init = || { t: 0, mouse: { x: 0, y: 0, down: Bool.False }, x: 640, y: 360 }

update! = |s| {
	step = 6
	{
		t: (Fb.time!() * 60 // 1000).to_u32_wrap(),
		mouse: Fb.mouse!(),
		x: s.x + (if (Fb.key!(19)) step else 0) - (if (Fb.key!(20)) step else 0),
		y: s.y + (if (Fb.key!(18)) step else 0) - (if (Fb.key!(17)) step else 0),
	}
}

pixel = |s, x, y, _width, _height| {
	dx = x - s.x
	dy = y - s.y
	if (x - s.mouse.x).abs() < 8 and (y - s.mouse.y).abs() < 8 {
		if (s.mouse.down) 0xFF4040 else 0xFFFFFF
	} else if dx * dx + dy * dy < 40 * 40 {
		0xFFFF00
	} else {
		(x.to_u32_wrap() + s.t) % 256 * 0x10000 + (y.to_u32_wrap() + s.t * 2) % 256 * 0x100 + 128
	}
}
