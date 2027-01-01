# Graphite Calc native local-state helper

Copy `storage.blood` into the app's Blood source directory. It exports
`storage.Snapshot`, `storage.Entry`, `storage.load()`, `storage.save(snapshot)`,
`storage.encode(snapshot)`, and `storage.decode(text)`.

`load` returns `Option<Snapshot>`; absent or invalid state yields None, which the
UI can replace by defaults. `save` returns false on any I/O, schema, or path
guard failure. Call using `provide { std.sys.SystemEnv, std.sys.SystemFs }`;
no extra FFI capability is needed. The app package must declare Env and Fs caps.

Windows uses the fully qualified LOCALAPPDATA path and stores only
`Graphite Calc/settings.v1`. Non-Windows hosts may use XDG_STATE_HOME or
HOME/.local/state. No working-directory fallback, network calls, arbitrary file
deletion, or external scripts are used. Reads and records are bounded, text
fields are hex-encoded UTF-8, malformed individual records are ignored, and
invalid preferences fall back to defaults. A file whose header belongs to an
unknown schema or whose contents are unreadable is preserved rather than
overwritten. Writes use the compiler's first-party `std.sys.Fs.write_atomic`
API. The directory and existing state file are checked for expected types.
The data is not encrypted, and concurrent application instances use
last-successful-write semantics.

State includes theme, accent, mode, degree preference, graphical-preview
preference, history visibility, motion preference, display precision,
decimal Ans/memory fallback strings, optional exact canonical integer/ratio
strings, and at most 100 history records with saved marker, mode and angle.
The UI determines how to preserve saved entries when its history cap is reached.

Verification with pinned Blood 0.0.30 and Debian LLVM/Clang 19 on Linux:
- `blood check --all-errors`: PASS
- `blood lint`: 0 findings
- `blood test --engine native`: 6/6 PASS (host-flavor Windows/POSIX path handling, codec, malformed records,
  exact >5000-digit ratio, in-memory isolation/unknown-version preservation,
  real temporary filesystem atomic write/reload/overwrite).
- The real filesystem test uses a freshly allocated temporary directory with
  deferred cleanup; no actual user's state or real LOCALAPPDATA is accessed.
  No test directory remained after execution.

Windows native filesystem verification is still required in the Windows CI
lane. Linux native test success does not establish Windows runtime success.

The first Windows CI run caught POSIX-only path convenience APIs rejecting Windows drive paths. The correction uses explicit host-flavor joins and Windows fully-qualified validation. The pure Windows path regression and all Linux native tests now pass; the updated Windows CI result is pending.
