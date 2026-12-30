package com.uibuild.example;

/**
 * JNI bridge to the Odin library (libuibuild.so), following Android Scaffold
 * Studio's java_xml_odin_jni shape: one small, stable Java surface, with
 * JNI_OnLoad in Odin registering the natives (see app/src/main/odin/jni.odin).
 *
 * Scaffold's generated bridge passes JSON payloads through a file for
 * larger requests; this skeleton keeps the payload to two ints because the
 * counter logic is two ints. Swap in the file bridge when payloads grow.
 */
public final class NativeBridge {
    // Action codes shared with odin/ffi/uib.h and odin/native/zig.
    public static final int ACTION_NONE = 0;
    public static final int ACTION_DEC = 1;
    public static final int ACTION_RESET = 2;
    public static final int ACTION_INC = 3;

    static {
        System.loadLibrary("uibuild");
    }

    private NativeBridge() {}

    /** Applies a counter action in Odin and returns the new count. */
    public static native int counterApply(int action, int count);
}
