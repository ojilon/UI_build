package uibuild_jni

// JNI entry point for the Android skeleton, following Android Scaffold
// Studio's register_natives pattern: JNI_OnLoad registers the Java methods
// on NativeBridge; the implementations are plain Odin procs.
//
// Build (per ABI, needs the Android NDK on PATH / ANDROID_NDK_HOME):
//   odin build app/src/main/odin -build-mode:shared \
//       -target:android_arm64 -out:libuibuild.so
//   # then copy to app/src/main/lib/arm64-v8a/libuibuild.so
//
// The counter rules below are the same ones the desktop UI, the C ABI
// (odin/ffi) and the Zig module apply — one logic, three hosts.

import "base:runtime"

import android "core:sys/android"

@(export)
JNI_OnLoad :: proc "c" (vm: ^android.JavaVM, reserved: rawptr) -> android.jint {
	_ = reserved
	android.jni_set_vm(vm)

	env: ^android.JNIEnv
	if vm->GetEnv((^rawptr)(&env), android.JNI_VERSION_1_6) != android.JNI_OK || env == nil {
		return android.JNI_ERR
	}

	bridge_class := env->FindClass("com/uibuild/example/NativeBridge")
	if bridge_class == nil {
		return android.JNI_ERR
	}
	defer env->DeleteLocalRef(bridge_class)

	methods := [?]android.JNINativeMethod {
		{"counterApply", "(II)I", rawptr(counter_apply)},
	}
	if env->RegisterNatives(bridge_class, &methods[0], android.jint(len(methods))) != android.JNI_OK {
		if env->ExceptionCheck() != android.JNI_FALSE {
			env->ExceptionClear()
		}
		return android.JNI_ERR
	}
	return android.JNI_VERSION_1_6
}

// counter_apply :: (action, count) -> new_count. Action codes match
// NativeBridge.java: 1 dec, 2 reset, 3 inc; anything else is a no-op.
counter_apply :: proc "c" (
	env: ^android.JNIEnv,
	class: android.jclass,
	action: android.jint,
	count: android.jint,
) -> android.jint {
	context = runtime.default_context()
	_ = env
	_ = class
	return counter_apply_impl(int(action), int(count))
}

counter_apply_impl :: proc(action: int, count: int) -> int {
	switch action {
	case 1: // dec
		return count - 1
	case 2: // reset (UI disables the button at 0; stay safe here too)
		return 0
	case 3: // inc
		return count + 1
	case:
		return count
	}
}
