app [size, pixel] { pf: platform "../platform/main.roc" }

size : () -> { width : I32, height : I32 }
size = || { width: 1280, height: 720 }

pixel : I32, I32, I32, I32, U64, { x : I32, y : I32, down : Bool } -> U32
pixel = |x, y, _width, _height, ms, mouse| {
	t = (ms * 60 // 1000).to_u32_wrap()
	if (x - mouse.x).abs() < 8 and (y - mouse.y).abs() < 8 {
		if (mouse.down) 0xFF4040 else 0xFFFFFF
	} else {
		(x.to_u32_wrap() + t) % 256 * 0x10000 + (y.to_u32_wrap() + t * 2) % 256 * 0x100 + 128
	}
}
