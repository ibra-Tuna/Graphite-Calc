# Security

## Supported versions

No native release is available yet. Only explicitly listed, verified release artifacts are official.

## Reporting

Do not post sensitive personal information, credentials, or exploitable vulnerability details in a public issue. Use GitHub's private vulnerability reporting when enabled in this repository. For non-sensitive bugs, open an issue describing the affected version, reproduction steps and expected behavior.

## Design

- Calculation input must be parsed and interpreted; never dynamically executed.
- Calculator does not fetch exchange rates or execute remote scripts.
- Build tools and package dependencies must be pinned and verified before release.
- Installer must not request administrator privileges unless strictly needed or modify unrelated files.
- Document signing status accurately and include SHA-256 checksums for published artifacts.
