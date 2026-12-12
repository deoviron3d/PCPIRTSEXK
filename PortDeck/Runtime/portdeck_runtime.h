/*
 * PortDeck runtime ABI (version 1).
 *
 * A game core is an iOS framework named <Name>.framework, embedded in the app, that
 * exports the functions below with C linkage. Only pd_create and pd_start are required;
 * every other function is optional and is skipped if missing.
 *
 * The shell owns the window, the CAMetalLayer, input, the HUD and the library. The core
 * owns everything else, including its own threads. pd_start must return promptly.
 *
 * Button ids match GameButton in Sources/Core/GameRuntime.swift:
 *   0 A, 1 B, 2 X, 3 Y, 4 LB, 5 RB, 6 LT, 7 RT, 8 L3, 9 R3, 10 Start, 11 Select,
 *   12 DpadUp, 13 DpadDown, 14 DpadLeft, 15 DpadRight
 * Axis ids: 0 left stick, 1 right stick (x right, y up, -1..1).
 */
#ifndef PORTDECK_RUNTIME_H
#define PORTDECK_RUNTIME_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Optional. If exported, must return 1 for this ABI. Older v1 cores may omit it. */
uint32_t pd_abi_version(void);

/* metal_layer is a CAMetalLayer*. Returns an opaque context, or NULL on failure. */
void*    pd_create(void *metal_layer);

/* game_path is the folder or file the user picked (may be empty). Return 0 on success. */
int32_t  pd_start(void *ctx, const char *game_path, int32_t width, int32_t height);

void     pd_resize(void *ctx, int32_t width, int32_t height);
void     pd_pause(void *ctx, int32_t paused);
void     pd_stop(void *ctx);

void     pd_button(void *ctx, int32_t button, int32_t pressed);
void     pd_axis(void *ctx, int32_t axis, float x, float y);
void     pd_look(void *ctx, float dx, float dy);               /* points, relative */
void     pd_pointer(void *ctx, float x, float y, int32_t down); /* 0..1 */

/* Total frames presented so far; the HUD derives FPS from this. */
uint64_t pd_frames(void *ctx);

/*
 * Optional hints added in 0.5.0. They are looked up with dlsym and skipped when absent, so
 * existing ABI v1 cores keep working unchanged. All are called on the main thread.
 *
 * pd_set_target_fps: user's frame-rate target in fps, or 0 for "automatic". Called after
 *   pd_start and whenever the user changes it. Use it to pace your presentation (for example
 *   with CAMetalDisplayLink / CADisplayLink preferredFrameRateRange) instead of rendering
 *   frames the display will never show.
 * pd_memory_warning: iOS sent a memory warning. Drop caches (shader/texture/translation
 *   caches, decoded audio) now; jetsam kills the process shortly after repeated warnings.
 * pd_thermal_state: 0 nominal, 1 fair, 2 serious, 3 critical. Reduce internal resolution,
 *   effects or CPU thread count at 2 and above.
 */
void     pd_set_target_fps(void *ctx, int32_t fps);
void     pd_memory_warning(void *ctx);
void     pd_thermal_state(void *ctx, int32_t level);

#ifdef __cplusplus
}
#endif
#endif
