/* uibuild C ABI — the embedding surface for C, Zig and Java (via JNI).
 *
 * Build the library with:
 *   odin build odin/ffi -build-mode:shared -out:libuibuild
 *
 * The functions below expose the canonical counter example (the same view
 * as examples/counter-native) so hosts can embed the Odin layout/hit logic without
 * linking Odin app code directly. Widget-general versions grow from here:
 * the pattern is (1) build an app+view on the Odin side, (2) export small
 * proc "c" wrappers with caller-owned buffers. See uib_c.odin.
 */
#ifndef UIBUILD_H
#define UIBUILD_H

#ifdef __cplusplus
extern "C" {
#endif

/* Library version string, e.g. "0.1.0". Never NULL. */
const char *uibuild_version(void);

/* Writes the counter scene JSON (count = `count`) into buf as a
 * NUL-terminated string. buf_cap includes the NUL.
 * Returns the number of bytes written excluding NUL, or -1 if buf_cap
 * is too small (nothing is written then). */
int uibuild_counter_scene_json(int count, char *buf, int buf_cap);

/* Hit-tests the counter layout at window coords (x, y) for the given count.
 * Returns an action code: 0 = none, 1 = decrement, 2 = reset, 3 = increment.
 * Reset is disabled (returns 0) when count == 0, matching the native UI. */
int uibuild_counter_hit(int count, float x, float y);

#ifdef __cplusplus
}
#endif

#endif /* UIBUILD_H */
