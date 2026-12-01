# Navspaces

This page introduces Navspaces, explains what makes it safe to run, and points you to the document that answers your next question. Read it first; it takes two minutes.

Navspaces helps you manage macOS Spaces (also called Desktops) across several displays, on macOS 26 and 27. It adds a row of small square tiles to the macOS menu bar, one tile for each **logical space**. A logical space is simply a set of Spaces that share a name on different displays, so one click on its tile switches every display at once. You can name displays and Spaces, see which apps are on a Space, and switch with a click. When macOS hides the menu bar item, a small floating bar stands in for it.

![The Navspaces tiles in the menu bar](docs/images/quick-start-menu-bar.svg)

The app is deliberately small and closed off. It has no network access, contains no third-party code and never updates itself. It needs exactly one permission, Accessibility, which it uses only to press your own "Switch to Desktop N" shortcuts. The built app is called `Navspaces.app`, and its bundle ID is `io.github.lefkona.Navspaces`.

**New here?** The [quick start](docs/08-user-manual.md#quick-start) gets you going in five steps, with pictures.

## The documentation

The documents below build on one another. The first four explain what the app must do, how it is built, how it looks and how it is kept secure; the next three cover how it is delivered, operated and tested; the last is the manual for everyday use.

| Doc | |
|---|---|
| [Requirements](docs/01-requirements.md) | What the app does, and why it isn't a WidgetKit widget |
| [Architecture](docs/02-architecture.md) | Technology choices and design |
| [UI and UX](docs/03-ui-ux.md) | Look and interactions |
| [Security](docs/04-security.md) | Threat model, controls, pen-test plan |
| [CI/CD](docs/05-ci-cd.md) | Repository, pipelines, releases |
| [Operations](docs/06-operations.md) | Install, set up, update, troubleshoot, uninstall, pen tests |
| [Pen-test report](docs/07-pen-test-report.md) | Results |
| [User manual](docs/08-user-manual.md) | Quick start with pictures, then everything the app does (also in the app: right-click the tiles › Help › User manual) |
| [Design notes](docs/superpowers) | Specs and plans of past features (historical; the docs above describe the app as it is) |

## Quick build

If you have macOS 26 or later with Xcode 26, you can build, test, check and install the app with these two lines:

```sh
swift test && scripts/bundle.sh 0.1.0 && scripts/security-check.sh
cp -R build/Navspaces.app /Applications/ && open /Applications/Navspaces.app
```

The full install steps, including how to download a release instead of building one, are in [Operations §6.1](docs/06-operations.md).

## License

Navspaces is released under the [MIT](LICENSE) license. Copyright 2026 Kamil Ośródka (github.com/lefkona).
