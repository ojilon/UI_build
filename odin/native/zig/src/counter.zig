//! Counter native module in Zig — the isolated-allowed-Zig piece.
//!
//! MyGo's native modules (examples/rust-native, plugins/) let an app call a
//! small library written in another language. In the Odin port Rust is gone;
//! Zig is allowed exactly here: small, self-contained native helpers with a
//! plain C ABI that Odin (or C/Java hosts) link against.
//!
//! This module is the counter's arithmetic as a native library: the same
//! inc/dec/reset rules the Odin UI applies, computed natively so a host can
//! keep authoritative state off the UI thread if it wants to.

export fn uibuild_zig_add(a: i32, b: i32) i32 {
    return a + b;
}

export fn uibuild_zig_counter_apply(action: i32, count: i32) i32 {
    // Action codes shared with odin/ffi/uib.h: 1 dec, 2 reset, 3 inc.
    return switch (action) {
        1 => count - 1,
        2 => if (count == 0) count else 0,
        3 => count + 1,
        else => count,
    };
}

export fn uibuild_zig_clamp01(v: f32) f32 {
    if (std.math.isNan(v)) return 0;
    return @min(1, @max(0, v));
}

const std = @import("std");

test "counter rules" {
    try std.testing.expectEqual(@as(i32, 1), uibuild_zig_counter_apply(3, 0));
    try std.testing.expectEqual(@as(i32, 0), uibuild_zig_counter_apply(1, 1));
    try std.testing.expectEqual(@as(i32, 0), uibuild_zig_counter_apply(2, 5));
    try std.testing.expectEqual(@as(f32, 0), uibuild_zig_clamp01(-1));
    try std.testing.expectEqual(@as(f32, 1), uibuild_zig_clamp01(2));
}
