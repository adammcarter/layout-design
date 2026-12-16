# Building and testing

Everything is built and tested through Xcode, driven by the Xcode MCP tools. One workspace holds the app project and three Swift packages, and one shared scheme decides what is built and tested.

## The pieces

```text
  LayoutDesign.xcworkspace            scheme: LayoutDesign
  ├─ App/LayoutDesign.xcodeproj       app target LayoutDesign, test target LayoutDesignTests,
  │                                   extensions QuickLookPreview, QuickLookThumbnail
  ├─ App/AppModules                   package: CanvasView, AppUI (+ tests)
  ├─ Shared                           package: Core*, DiagramFiles, CanvasRender, DiagramPictures, MermaidRender, AgentPresence (+ tests)
  └─ Agent                            package: AgentMCP, AgentCLI, canvas (+ tests)
```

## Open, build, test

1. Open `LayoutDesign.xcworkspace` with `XcodeOpenWorkspace`, and make `LayoutDesign` the active scheme.
2. Build with `BuildProject`; test with `RunAllTests` or `RunSomeTests`; list tests with `GetTestList`.

Never open a package folder on its own, and never run `swift build`, `swift test` or `xcodebuild` in the shell. The one place `xcodebuild` runs is the release workflow on GitHub's own runners (see Packaging a release).

## The scheme rule

Xcode does not set up testing for a package inside a workspace. The shared scheme, `LayoutDesign.xcworkspace/xcshareddata/xcschemes/LayoutDesign.xcscheme`, lists every module and test target by hand.

- Add every new module and every new test target to it.
- Then confirm the new target's tests appear in `GetTestList`. A test target missing from the scheme never runs and still looks green.
- Xcode can miss a newly added file, so a green build does not prove it compiled. Confirm a new file in the test list or the build log. Touching `Shared/Package.swift` (timestamp only) makes Xcode rescan.

## The Xcode server

The Xcode MCP server keeps workspaces in memory for as long as it runs. Three rules follow.

- **Never let `XcodeOpenWorkspace` time out, and never retry one that did.** A timed-out open leaves the server holding a stale copy of the workspace: later opens hand back the same copy, and changes to the workspace file are not seen.
- **If the workspace is already stuck** (it lists `Shared` and `AppModules` but not `LayoutDesign`), package work still builds and tests, but the app and its tests are silently left out. To build or test the app, copy the working tree to a scratch folder and open the copy's workspace. The stuck copy clears when the server restarts; it is not a reason to ask for one.
- **Open only `LayoutDesign.xcworkspace`.** A package or project held by one workspace cannot be used by another. Prove a change to the project or workspace in a scratch copy of the tree.

## Project files

- Xcode projects use Xcode's JSON project file, `project.xcproj` inside the `.xcodeproj`, never `project.pbxproj`. Create a project with `XcodeNewProject`.
- After a hand edit of `project.xcproj`, run `xcrun xcprojformatter --update`. Finish hand edits before the server opens the project.
- The workspace and the scheme have no JSON form, so they stay as Xcode writes them.

## The app project

`App/LayoutDesign.xcodeproj`, with its files in `App/LayoutDesign/`, a folder Xcode keeps in step with the disk: add a file by putting it there.

- It holds only `LayoutDesignApp.swift` (which starts `AppUI`'s `DiagramViewerScene`), the app icon, the asset catalogue and `Info.plist`, and the two Quick Look extensions in `App/QuickLookPreview/` and `App/QuickLookThumbnail/`, which link `DiagramPictures` from `../Shared` ([quick-look.md](quick-look.md)).
- Mac only, macOS 27, Swift 6, warnings are errors. All three packages build with `-warnings-as-errors` too.
- The app icon is `AppIcon.icon`, an Icon Composer file; its name matches `ASSETCATALOG_COMPILER_APPICON_NAME` (`AppIcon`), so Xcode uses it over the empty `AppIcon` set in the asset catalogue and builds `AppIcon.icns` and `Assets.car` from it. Edit it in Icon Composer.
- `Info.plist` declares the `.diagram` file type and is merged into the one Xcode generates.
- The sandbox comes from build settings (`ENABLE_APP_SANDBOX`); there is no entitlements file.
- App identifiers start `com.adammcarter.`. A scratch or spike app never claims the `.diagram` type or an identifier that starts with the real app's.

`LayoutDesignTests` (`App/LayoutDesignTests/`) is not hosted by the app. `BuiltAppTests` reads the built app from the outside and never starts it: the bundle identifier, the exported `.diagram` type (JSON, role Editor), and the sandbox with read and write access to files the person picks, and that the `canvas` built beside it reports the app's version. `BuiltQuickLookTests` reads the two extensions the same way.

## Outside libraries

The only outside libraries are in `Agent/Package.swift`:

| Library | Pinned from | Package identity | Product |
|---|---|---|---|
| `modelcontextprotocol/swift-sdk` | 0.12.1 | `swift-sdk` | `MCP` |
| `apple/swift-argument-parser` | 1.8.2 | `swift-argument-parser` | `ArgumentParser` |

The exact versions, with what they pull in, are recorded in `Agent/Package.resolved`, which `swift package resolve` writes. Before opening a fresh copy of the tree, `swift package resolve --package-path Agent` fetches them, so the workspace's first open does not wait on the network. It is the one SwiftPM command run in the shell.

`canvasTests` launches the built `canvas` from the products folder beside its test bundle and speaks JSON-RPC to it over real stdin and stdout, in a fresh project folder and without showing anything.

## Packaging a release

`scripts/package-app` puts the agent's tool and the skills inside an app Xcode built. It builds nothing.

```text
  scripts/package-app --app <built LayoutDesign.app> --canvas <built canvas> \
                      --skills Agent/Plugin/skills \
                      --identity <signing identity, or - for ad hoc> --output <folder>

  <folder>/LayoutDesign.app/Contents/
  ├─ MacOS/LayoutDesign
  ├─ PlugIns/QuickLook*.appex               Xcode embeds them; signed again, keeping their sandbox
  ├─ Helpers/canvas                         hardened runtime, no entitlements
  ├─ Resources/Shared_MermaidRender.bundle  the one copy, used by the app and canvas
  └─ Resources/skills/<skill>/SKILL.md      the Agent Skills, as in Agent/Plugin/skills
```

- It copies the app with `ditto`, adds `Helpers/canvas` and `Resources/skills`, signs other code in `MacOS`, `Frameworks` and `PlugIns` (the Quick Look extensions, keeping their entitlements), then the helper (identifier `com.adammcarter.LayoutDesign.canvas`), then the app with the entitlements read from the built app.
- It refuses a built app without both Quick Look extensions in `PlugIns`, a skills folder with a skill that has no `SKILL.md`, a built app that already has `Helpers` or `Resources/skills`, an output folder that already holds the app, or one under `/Applications`, `/System` or `/Library`.
- It then checks the copy: `codesign --verify --deep --strict`, no sandbox entitlement on the helper, the sandbox on both extensions, one Mermaid bundle, the skills the same as the source with a `SKILL.md` in every folder, `canvas --version` equal to the app's `CFBundleShortVersionString`, and `canvas mcp` answering `initialize` and listing 14 tools and drawing a Mermaid block in a temporary project. Any failure stops it with a sentence.
- The app's `MARKETING_VERSION` is the version; `AgentMCPServer.version` is set to the same string, and the Claude Code plugin's `Agent/Plugin/.claude-plugin/plugin.json` carries it too. `BuiltAppTests` also runs the built `canvas --version` from the products folder and compares it.

### The release workflow

`.github/workflows/release.yml` runs on GitHub's `xcode-27` runner with Xcode 27.2, and is the only place `xcodebuild` runs.

```text
  test job (reports only)          build job (contents: read)                 publish job (contents: write, tags only)
  └─ xcodebuild test, one at a time ├─ pin packages from Agent/Package.resolved ├─ fetch LayoutDesign.zip
                                    ├─ xcodebuild build Release, signed ad hoc  └─ gh release create vX.Y.Z LayoutDesign.zip
  ├─ tag = "v" + CFBundleShortVersionString (tags only)
  ├─ scripts/package-app --identity -
  └─ ditto -c -k --keepParent → LayoutDesign.zip (workflow artifact)
```

- A push of a tag `vX.Y.Z` runs all three jobs and publishes the release `vX.Y.Z` with the one asset `LayoutDesign.zip`, which holds `LayoutDesign.app` at its top level. The latest one is always at `https://github.com/adammcarter/layout-design/releases/latest/download/LayoutDesign.zip`.
- The test job reports and never holds the release back: on the runner's virtual display some canvas animation and bottom bar tests fail that pass in Xcode. The tests run one at a time (`-parallel-testing-enabled NO`): the hosted runner has 3 cores, and there the `CoordinatedDiagramFile` deadline tests hang when they run side by side.
- Run by hand (`gh workflow run release.yml --ref <branch>`), it tests, builds and packages, keeps `LayoutDesign.zip` as a workflow artifact, and publishes nothing.
- Signing is ad hoc (`CODE_SIGN_IDENTITY=-`): the app is not notarised, so it is fetched with `curl`, which sets no quarantine flag, not with a browser.

To cut a release:

1. Run the full suite with `RunAllTests` in Xcode: 0 failed, 0 skipped. This is the release gate.
2. Set the new version in `MARKETING_VERSION` (all four targets in `project.xcproj`), `AgentMCPServer.version` and `plugin.json`, and commit it to `main`.
3. Tag that commit `vX.Y.Z` and push the tag. The workflow refuses a tag that does not name the app's version.

## Commits: format and lint

`.githooks/pre-commit` runs on every commit once git's `core.hooksPath` is `.githooks`; a fresh clone sets it with `git config core.hooksPath .githooks`. It runs SwiftFormat on the staged Swift files, re-stages them, then runs SwiftLint with `--strict`. Any finding refuses the commit. Never bypass it.

Rules in `.swiftlint.yml` worth knowing:

- `core_imports_only_core`: a `Core` module imports only `Core` modules. This is a lint rule, not a test; tests never read source text.
- `legacy_concurrency`: GCD, locks, threads and `OperationQueue` are refused; use Swift Concurrency.
- `unchecked_sendable`: `@unchecked Sendable` is refused.
- `identifier_name` allows the short names `x`, `y`, `id` and `to`; other short names can fail it.

## Layout samples

CoreLayout is scored against fixed samples in `Shared/Tests/CoreLayoutTests/Support/Samples`: `LayoutSample`, `GroupedSample` and the note lists in `NoteSamples`. Each set is split into samples that may be tuned on and samples held out.

- A held-out sample or sealed note list is not looked at while tuning. It is judged once, after the code is frozen, and is a regression sample after that.
- `NoteSamples+HeldOutSecond.swift` is still sealed: do not open it.
- A fresh verdict needs fresh samples, written by someone who has not seen the results.
- The samples hold frozen numbers from the earlier web plugin's layout. Tests read nothing of the old plugin at run time.
## UI checks

There is no UI test target yet. Anything that clicks, types, moves the pointer or drives the app's window runs in a virtual Mac, never on a machine someone is working on. A pinch and a two-finger double tap cannot be posted as real input, so pinch zoom is checked by hand.

## Known limits

- Whether the app starts and draws a file is not covered by an automated test.
- A timed-out open stays stale until the Xcode server restarts.
