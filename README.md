# roc-framebuffer

![The demo: an animated gradient, a yellow circle moved with the arrow keys, green dots dropped by clicking, and the mouse square](docs/screenshot.png)

A Roc platform that draws a window pixel by pixel, like a fragment shader. The Zig host calls your pure `pixel` function for every pixel, spread across all CPU cores.

## Requirements

- [Zig](https://ziglang.org) 0.17.1 to build the host
- [Roc](https://www.roc-lang.org) to run apps
- Linux: `libx11-dev`, `libx11-xcb-dev` and `libxcb-present-dev`
- macOS: the Xcode command line tools

## Build and run

```sh
zig build
roc --opt=speed examples/demo.roc
```

## App

```roc
size : () -> { width : I32, height : I32 }
init : () -> (State, List(Item))
update! : State, List(Item) => (State, List(Item))
pixel : State, List(Item), I32, I32, I32, I32 -> U32
```

Each frame the host calls `update!` once on one thread, then calls `pixel(state, items, x, y, width, height)` for every pixel in parallel. `pixel` returns `0xRRGGBB`.

`State` and `Item` are types you choose. Only `update!` can use the platform's effects:

| Effect | Returns |
|---|---|
| `Fb.key!(code)` | whether a key is held: uppercase ASCII, arrows `17` up, `18` down, `19` right, `20` left |
| `Fb.mouse!()` | `{ x, y, down }` |
| `Fb.time!()` | milliseconds since start |

See `examples/demo.roc`.

## Settings

Environment variables read at startup:

| Variable | Default | Effect |
|---|---|---|
| `ROC_FB_VSYNC` | `1` | `0` stops waiting for the display's vblank, so the frame rate is no longer capped at the refresh rate. Frames the display cannot show are dropped or tear. |
| `ROC_FB_PIPELINE` | `0` | `1` renders the next frame while the window presents the current one, at the cost of one frame of input lag and a second framebuffer. It only raises the frame rate with vsync off, or when rendering a frame takes almost a whole display refresh so that presenting it would miss the next vblank. |

## Caveats

**Use `--opt=speed` or a built binary, not plain `roc demo.roc`.** In its default dev mode, `roc file.roc` runs the app through Roc's machine-code shim instead of linking it. Every call into Roc becomes several times slower and gets much worse across threads: the demo drops from about 1 ms per frame to about 175 ms. `roc build --opt=dev` followed by running the binary does not have this problem.

**Keep `State` and `Item` free of reference-counted types.** Use only numbers, records and tuples, never `List`, `Str` or `Box`. Each `pixel` call copies the state and the items it reads, so any list inside them gets its reference count updated by every thread on every call. The results stay correct but rendering gets over 100× slower. The items list itself is fine: the host freezes its reference count while rendering.

**Loop with `while`, not `for`, in `pixel`.** In dev builds, a `for` loop allocates on every pixel.

Tested on Windows. CI builds the host for Linux and macOS, but it has not been run there.

## Third-party

- [fenster](https://github.com/zserge/fenster) (MIT) for the window and input, modified in `vendor/fenster`
