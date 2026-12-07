app [main!] { pf: platform "../platform/main.roc" }

import pf.Fb

width = 1280
height = 720

main! = || {
	var $pixels = Fb.open!(width, height)
	var $open = Bool.True
	while $open {
		next = Fb.update!(frame($pixels, (Fb.time!() * 60 // 1000).to_u32_wrap(), Fb.mouse!()))
		$pixels = next.pixels
		$open = next.open
	}
}

frame : List(U32), U32, { x : I32, y : I32, down : Bool } -> List(U32)
frame = |pixels, t, mouse| {
	var $out = pixels
	var $i = 0
	while $i < $out.len() {
		x = ($i % width).to_i32_wrap()
		y = ($i // width).to_i32_wrap()
		color =
			if (x - mouse.x).abs() < 8 and (y - mouse.y).abs() < 8 {
				if (mouse.down) 0xFF4040 else 0xFFFFFF
			} else {
				(x.to_u32_wrap() + t) % 256 * 0x10000 + (y.to_u32_wrap() + t * 2) % 256 * 0x100 + 128
			}
		$out = match $out.set($i, color) {
			Ok(list) => list
			Err(OutOfBounds) => []
		}
		$i = $i + 1
	}
	$out
}
