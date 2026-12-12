# Runtime ABI v1

A core is `<Name>.framework`, embedded in the app's `Frameworks/` folder, exporting the C
functions in `Runtime/portdeck_runtime.h`. The shell loads it with `dlopen`, resolves the
symbols with `dlsym`, and never links against it, so a core can change without rebuilding
the launcher.

| Function | Required | Notes |
|---|---|---|
| `pd_create(metal_layer)` | yes | `CAMetalLayer*`. Return a context pointer. |
| `pd_start(ctx, path, w, h)` | yes | Return 0 on success. Return quickly; run the game on your own thread. |
| `pd_resize`, `pd_pause`, `pd_stop` | no | Lifecycle. |
| `pd_button`, `pd_axis`, `pd_look`, `pd_pointer` | no | Input from touch or controller. |
| `pd_frames(ctx)` | no | Total presented frames; used for the FPS counter. |
| `pd_set_target_fps(ctx, fps)` | no | 0.5.0. User frame-rate target (0 = auto). Pace presentation instead of rendering frames the display never shows. |
| `pd_memory_warning(ctx)` | no | 0.5.0. iOS memory warning: drop translation/shader/texture caches now. |
| `pd_thermal_state(ctx, level)` | no | 0.5.0. 0 nominal, 1 fair, 2 serious, 3 critical. Lower internal quality at 2+. |

Use the layer's `drawableSize` as the render size. The shell already applies the resolution
scale and aspect, and handles Fit/Fill when presenting.

To add a core: embed the framework in `project.yml` as a dependency, then add a game in the
app, pick **Native core**, and enter the framework name.


## Runtime ABI versioning and embedding

ABI v1 cores may optionally export `uint32_t pd_abi_version(void)`. If present, it must return `1`. PortDeck rejects a core that reports a different version before creating a context. Older v1 cores that do not export this optional function remain supported.

Native cores must be compiled for supported iOS device architectures, signed, and embedded in `PortDeck.app/Frameworks` through the Xcode Embed Frameworks build phase. The framework's `CFBundleExecutable` must resolve to a file inside that framework bundle. PortDeck deliberately does not download executable frameworks or load code from the Documents directory: iOS code-signing and platform policy require executable code to be part of the signed app build.

Before opening the player, PortDeck preflights the framework name, bundle, executable path, and runtime mode. The runtime still validates required `pd_create` and `pd_start` symbols with `dlopen`/`dlsym`; missing symbols fail with a diagnostic instead of falling back to the demo renderer.

## Performance contract (0.5.0)

- The shell may change `drawableSize` at any time (resolution scale, adaptive resolution). Handle `pd_resize` without recreating the whole swapchain or flushing pipelines; the shell snaps the scale to 0.1 steps and settles slowly to keep these events rare.
- All three optional hints above arrive on the main thread; return quickly and hand work to your own threads.
- Adaptive resolution only reacts to frame rate when the user picked an explicit target; otherwise it reacts to thermal state and Low Power Mode only.
