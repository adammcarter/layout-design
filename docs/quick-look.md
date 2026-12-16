# Quick Look

Pressing space on a `.diagram` file in Finder shows the drawing, and Finder's icon for the file is the drawing too. Two app extensions inside `LayoutDesign.app` do this, both for the type `com.adammcarter.layout-design.diagram`, both drawing with the same picture maker the agent's `get_picture` uses.

## The pieces

```text
  LayoutDesign.app/Contents/PlugIns/
  ├─ QuickLookPreview.appex     space bar     PreviewProvider   (QLPreviewProvider, data-based)
  └─ QuickLookThumbnail.appex   Finder icon   ThumbnailProvider (QLThumbnailProvider)
            │
            ▼
  DiagramPictures (Shared): DiagramFilePicturer ──▶ DiagramFile.read ──▶ DiagramPicturer
                                                                         └─▶ ScenePicture (CanvasRender)
```

| Target | Folder | What it does |
|---|---|---|
| `QuickLookPreview` | `App/QuickLookPreview/` | `providePreview(for:)` answers a `QLPreviewReply` holding a PNG of the whole diagram, at 2 pixels a point, less to keep each side within 4,096 pixels. Its content size is the PNG's size at 2 pixels a point. |
| `QuickLookThumbnail` | `App/QuickLookThumbnail/` | `provideThumbnail(for:_:)` draws the whole diagram fitted inside `maximumSize` at the request's `scale`, its shape kept, into the `QLThumbnailReply`'s Core Graphics context. |

Each provider is a few lines. Everything else is in `DiagramFilePicturer`, in the Shared module `DiagramPictures`, so it is tested in `DiagramPicturesTests`.

## How a picture is made

1. `DiagramFile.read(contentsOf:)` reads the file. A file that cannot be read or is not a diagram this version reads throws `DiagramFilePictureError.unreadable` with the reason; the provider passes it on, and Quick Look shows its own fallback (the generic preview, or the type's icon). Nothing crashes.
2. `DiagramPicturer` builds the scene as the app lays it out and paints it with `ScenePainter`, always in the light appearance, on the canvas colour with the usual 40-point margin, no grid and no marks.
3. The scale is the largest that fits the size asked, at most the finest given (`DiagramPicturer.scale(fitting:within:finest:)`), stepped down until the rounded-up pixels fit. A diagram of any size is scaled down to fit; the thumbnail may scale a small one up. A size with no room throws `notDrawn`.

## Mermaid blocks

Quick Look never draws Mermaid. Drawing Mermaid needs a web view (`MermaidRender`), which a sandboxed process only starts with the outgoing network entitlement, and the extensions have none. So every figure's card shows its title and the sentence "Open the diagram in Layout Design to see this drawing." (`DiagramFilePicturer.placeholderSentence`). The extensions do not link `MermaidRender`, so the app keeps one copy of its bundle.

## Sandbox

Both extensions are sandboxed (`ENABLE_APP_SANDBOX`) with read-only access to the files they are shown (`ENABLE_USER_SELECTED_FILES = readonly`, Xcode's default for these templates) and no other entitlement. `BuiltQuickLookTests` checks this in the built app.

## Info.plist

Each extension's `Info.plist` names its extension point (`com.apple.quicklook.preview` or `com.apple.quicklook.thumbnail`), its principal class, and the diagram type in `QLSupportedContentTypes`. The preview sets `QLIsDataBasedPreview`. Their versions match the app's `MARKETING_VERSION`.

## How it is tested

- `DiagramPicturesTests`: a small diagram, an empty one, a 200-box one fitted to several sizes, a broken file, a missing file, a size with no room, and a Mermaid block's placeholder.
- `BuiltQuickLookTests` (in `LayoutDesignTests`) reads the built app from outside: both extensions in `Contents/PlugIns` and nothing else, each one's extension point, principal class and type, the data-based preview, and each one's sandbox.
- `scripts/package-app` signs both extensions and checks they are present and sandboxed.

## Known limits

- The providers themselves are not run by a test: the request types cannot be made outside Quick Look. Whether Finder shows the preview and icon is checked by hand.
- Mermaid blocks show a placeholder, not their drawing.
