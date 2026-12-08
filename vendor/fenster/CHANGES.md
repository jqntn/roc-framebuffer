# Changes from upstream

Based on [zserge/fenster](https://github.com/zserge/fenster) at `e700581`. Only `fenster.h` is modified.

## All platforms

- `fenster_loop` blocks until the next display vblank instead of returning immediately, unless the new `vsync` field is 0.

## Windows

- Window is sized so the client area matches the framebuffer, and centered on screen.
- Framebuffer is scaled to cover the client area with aspect ratio kept (`StretchDIBits`), replacing the memory DC + `BitBlt` copy.
- Mouse coordinates are mapped back to framebuffer space.
- Vblank sync via `DwmFlush`. Links `dwmapi`.
- `fenster_loop` paints the current frame (`UpdateWindow`), waits for vblank, then processes messages, so input is read right before the host renders the next frame.

## Linux

- Window is not resizable (min and max size hints set to the framebuffer size).
- Frames are drawn to a pixmap and shown with the X Present extension; `fenster_loop` waits for `PresentCompleteNotify`. With `vsync` 0 it presents with `XCB_PRESENT_OPTION_ASYNC`.
- `fenster_open` fails if Present is unavailable. Links `X11-xcb`, `xcb`, `xcb-present`.
- `fenster_loop` draws from the current `f->buf`, so the host can swap buffers between frames.

## macOS

- Vblank sync via a `CVDisplayLink` signalling a semaphore; `fenster_loop` waits on it (100 ms timeout) and drains extra signals. With `vsync` 0 it only drains.
- `fenster_open` fails if the display link cannot be created. Links `CoreVideo`.
- `fenster_loop` handles every pending event instead of one per call.
