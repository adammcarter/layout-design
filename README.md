# Layout Design

A diagram canvas that a person and an agent share. The agent draws boxes, groups, arrows and notes in a `.diagram` file in the project's `diagrams/` folder; the person sees the same diagram, and edits it by hand, in the Layout Design Mac app.

Every agent gets the same two things: the `canvas` tool, an MCP server on stdio, and the skills, Agent Skills folders in [`Agent/Plugin/skills/`](Agent/Plugin/skills). Each agent below adds only a thin layer to wire them in.

## Install the app

Install Layout Design in `/Applications`. The tool comes inside it, at `/Applications/LayoutDesign.app/Contents/Helpers/canvas`.

## Claude Code

In Claude Code:

```text
/plugin marketplace add adammcarter/layout-design
/plugin install layout-design@layout-design
```

The plugin brings the tool, the skills, a hook that tells Claude your edits before each prompt, and a watcher that tells it when you pause editing a diagram it has open. Its `libexec/canvas` runs the tool from `/Applications/LayoutDesign.app`, else from the first app Spotlight finds with Layout Design's bundle id; set `LAYOUT_DESIGN_APP` to an app's path, or `LAYOUT_DESIGN_CANVAS` to a `canvas` binary, to choose another.

## OpenCode

Add the tool to `opencode.json`, in the project or in `~/.config/opencode/`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "canvas": {
        "type": "local",
        "command": ["/Applications/LayoutDesign.app/Contents/Helpers/canvas", "mcp"]
      }
    }
  }
}
```

Then give it the skills: from a clone of this repository, copy the skill folders into `~/.config/opencode/skills/` (or a project's `.opencode/skills/`):

```sh
mkdir -p ~/.config/opencode/skills
cp -R Agent/Plugin/skills/* ~/.config/opencode/skills/
```

OpenCode does not get the hook or the watcher yet. Your edits still reach it, in the answer of its next canvas call and through `get_changes`.

## Other agents

- **Any MCP client**: run `/Applications/LayoutDesign.app/Contents/Helpers/canvas` with the argument `mcp` as a stdio server.
- **Any Agent Skills reader**: point it at, or copy, the folders in `Agent/Plugin/skills/`.

## More

How the project works is in [`docs/`](docs/README.md); the tool is described in [`docs/agent-tool.md`](docs/agent-tool.md).

## Build from source

Needs macOS 27 and Xcode 27. Open `LayoutDesign.xcworkspace`, pick the `LayoutDesign` scheme, and run. Tests run from the same scheme (Product ▸ Test).

## Licence

MIT, see [`LICENSE`](LICENSE). Bundled third-party code and its licences are listed in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
