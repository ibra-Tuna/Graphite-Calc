# Native port status

The source on this branch is under verification, not a finished Windows release. The project is built with actual Blood source code and native UI components; no WebView or browser is part of the native implementation.

- Blood 0.0.30 and pinned first-party package dependencies.
- Native engine: 21 groups passed on Linux x86-64 with Clang 19.1.7. Exact arithmetic, integer powers and factorials use rational arithmetic; transcendental functions, graph sampling and specialized solvers use binary64. See [ENGINE.md](ENGINE.md) for numeric contracts and limitations.
- Native storage: 5 groups passed through the actual Linux host filesystem and codec tests, including malformed data recovery, exact Ans/memory, bounded state and atomic writes. See [STORAGE.md](STORAGE.md).
- Native UI package: compiler check passed for shell and nine mode screens, exact engine, persistence, graph canvas, wipe/splash animations and native self-test and GUI smoke entry points. Full UI runtime verification, complete native expression typesetting, clipboard and desktop integration are still in progress.
- Windows builds, installer and actual GUI acceptance are **not yet verified**. The Windows workflow is designed to fail if these checks cannot complete.

CI is a candidate verification mechanism, not automatic release publication. No user-facing native installer is claimed.
