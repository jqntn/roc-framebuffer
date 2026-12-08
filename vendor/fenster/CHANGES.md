# Changes from upstream

Based on [zserge/fenster](https://github.com/zserge/fenster) at `e700581`. Only `fenster.h` is modified.

## All platforms

- `fenster_loop` blocks until the next display vblank instead of returning immediately.

## Windows

- Window is sized so the client area matches the framebuffer, and centered on screen.
- Framebuffer is scaled to cover the client area with aspect ratio kept (`StretchDIBits`), replacing the memory DC + `BitBlt` copy.
- Mouse coordinates are mapped back to framebuffer space.
- Vblank sync via `DwmFlush`. Links `dwmapi`.

## Linux

- Window is not resizable (min and max size hints set to the framebuffer size).
- Frames are drawn to a pixmap and shown with the X Present extension; `fenster_loop` waits for `PresentCompleteNotify`.
- `fenster_open` fails if Present is unavailable. Links `X11-xcb`, `xcb`, `xcb-present`.
- `fenster_loop` draws from the current `f->buf`, so the host can swap buffers between frames.

## macOS

- Vblank sync via a `CVDisplayLink` signalling a semaphore; `fenster_loop` waits on it (100 ms timeout) and drains extra signals.
- `fenster_open` fails if the display link cannot be created. Links `CoreVideo`.
