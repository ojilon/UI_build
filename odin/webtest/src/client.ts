// Typed IPC client for pages shown in a webview — the TypeScript twin of
// MyGo's generated client (docs/bindings.md in the Go tree: "the TypeScript
// client is generated from your Go code"). In the Odin port the host side
// will be Odin services bound over the same bridge; the page-side API stays
// exactly this: `await Counter.get()` instead of stringly `mygo.call(...)`.
//
// Transport order:
//   1. `window.uibuild.call(method, args)` — injected by a native host
//      (WebView2 on Windows today; Android WebView via the JNI bridge later).
//   2. `fetch("POST /ipc/<method>")` — dev server / tests.
//
// The native-UI path needs none of this; it exists for the mixed mode where
// a window shows a web page whose frontend calls Odin.

export interface UibTransport {
  call(method: string, args: unknown[]): Promise<unknown>;
}

interface UibHost {
  call?: (method: string, args: unknown[]) => Promise<unknown>;
}

declare global {
  interface Window {
    uibuild?: UibHost;
  }
}

export function browserTransport(): UibTransport {
  return {
    async call(method, args) {
      const host = window.uibuild;
      if (host && typeof host.call === "function") {
        return host.call(method, args);
      }
      const res = await fetch(`/ipc/${encodeURIComponent(method)}`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(args),
      });
      if (!res.ok) throw new Error(`uibuild ipc ${method} failed: HTTP ${res.status}`);
      return (await res.json()) as unknown;
    },
  };
}

export class UibClient {
  readonly transport: UibTransport;
  constructor(transport: UibTransport = browserTransport()) {
    this.transport = transport;
  }
  async call<T>(method: string, ...args: unknown[]): Promise<T> {
    return (await this.transport.call(method, args)) as T;
  }
}

// Example bindings, as a generator would emit them from an Odin service
// struct with methods Get/Inc/Dec/Reset. Hand-written here until the
// Odin-side service registry lands; the shape is the contract.
export const Counter = {
  async get(client: UibClient): Promise<number> {
    return client.call<number>("Counter.get");
  },
  async increment(client: UibClient): Promise<number> {
    return client.call<number>("Counter.inc");
  },
  async decrement(client: UibClient): Promise<number> {
    return client.call<number>("Counter.dec");
  },
  async reset(client: UibClient): Promise<number> {
    return client.call<number>("Counter.reset");
  },
};
