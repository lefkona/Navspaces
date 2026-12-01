# Security

This page tells you where to find Navspaces' security design and its latest test results, and sums up the promises the app makes.

The threat model, the controls that answer each threat and the pen-test plan are described in [docs/04-security.md](docs/04-security.md). The latest results of those tests are recorded in [docs/07-pen-test-report.md](docs/07-pen-test-report.md).

In short, the app has no network access, no third-party code, no scripts, no helper programs and no entitlements, and it runs with the hardened runtime. Its only permission is Accessibility, which it uses solely to press your own "Switch to Desktop N" shortcuts.
