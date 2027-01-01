# Contributing

Use descriptive feature branches and pull requests. Keep native Windows implementation, engine, tests, installer and assets isolated. Never merge code that fails its applicable build and test checks. Avoid force pushes to main.

- Target the pinned Blood release and preserve the calculator's design and established mode behavior.
- For calculation changes, provide input/expected-output regression coverage and explain precision assumptions.
- Keep dependencies minimal, pin them, and include their license notices.
- Do not claim Windows or installer verification from Linux-only results.
- Release only verified Windows-native artifacts, never an HTML substitute.

Before submitting, review [native parity and release gates](docs/parity.md).

Project license is not yet selected; avoid assuming that contribution of third-party code or licensing permissions is authorized.
