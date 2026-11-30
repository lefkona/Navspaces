# Navspaces

Manage macOS Spaces (Desktops) across several displays: a row of small square tiles in the macOS menu bar (macOS 26 and 27). Spaces with the same name on different displays form one **logical space** with one tile, and one click switches every display to it. Name displays and Spaces, see which apps are on a Space, and switch with a click. When macOS hides the menu bar item, a small floating bar stands in.

![The Navspaces tiles in the menu bar](docs/images/quick-start-menu-bar.svg)

- No network access, no third-party code, no auto-update.
- Needs one permission: Accessibility (to press your own "Switch to Desktop N" shortcuts).
- The built app is called `Navspaces.app` (bundle ID `io.github.lefkona.Navspaces`).

**New here?** The [quick start](docs/08-user-manual.md#quick-start) gets you going in five steps, with pictures.

| Doc | |
|---|---|
| [Requirements](docs/01-requirements.md) | What it does and why it isn't a WidgetKit widget |
| [Architecture](docs/02-architecture.md) | Technology choices and design |
| [UI and UX](docs/03-ui-ux.md) | Look and interactions |
| [Security](docs/04-security.md) | Threat model, controls, pen-test plan |
| [CI/CD](docs/05-ci-cd.md) | Repository, pipelines, releases |
| [Operations](docs/06-operations.md) | Install, set up, update, troubleshoot, uninstall, pen tests |
| [Pen-test report](docs/07-pen-test-report.md) | Results |
| [User manual](docs/08-user-manual.md) | Quick start with pictures, then everything the app does (also in the app: right-click the tiles › Help › User manual) |
| [Design notes](docs/superpowers) | Specs and plans of past features (historical; the docs above describe the app as it is) |

Quick build (macOS 26+, Xcode 26):
```sh
swift test && scripts/bundle.sh 0.1.0 && scripts/security-check.sh
cp -R build/Navspaces.app /Applications/ && open /Applications/Navspaces.app
```

Full install steps, including downloading a release instead of building: [Operations §6.1](docs/06-operations.md).

## License

[MIT](LICENSE). Copyright 2026 Kamil Ośródka (github.com/lefkona).
