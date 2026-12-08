<p align="center">
  <img src="https://raw.githubusercontent.com/VizzleTF/alerse/main/artwork/alerse_256.png" width="120" alt="The Alerse icon">
</p>

<h1 align="center">Alerse for macOS</h1>

<p align="center">The macOS build of Alerse, a sidebar browser for people moving from Arc.</p>

macOS builds of [Alerse](https://github.com/VizzleTF/alerse), an Arc-style browser on
ungoogled-chromium. This repository builds the
[alerse](https://github.com/VizzleTF/alerse) patch series on top of
[ungoogled-chromium-macos](https://github.com/ungoogled-software/ungoogled-chromium-macos);
both are git submodules.

Builds for Apple Silicon, on Chromium 158.0.8127.88 (ungoogled-chromium-macos at its
[pull request 380](https://github.com/ungoogled-software/ungoogled-chromium-macos/pull/380),
dece8b4, until upstream releases 158).
Builds are made locally, not in CI. Releases are pre-releases; up to 0.1.0 they were
`--fast` builds, from 0.1.7 official ones (ThinLTO and PGO).

On macOS Alerse keeps the platform's look, as Arc does there: the window buttons and
the menu bar stay, the sidebar's logo opens Chromium's app menu, and there is no Arc for
Windows top bar and no Alt+1 to Alt+9 (Option+digit types characters). The sidebar,
the Space bar, the command bar and the rest are the same on every platform; see
[Features](https://github.com/VizzleTF/alerse#features) and
[Differences from Arc](https://github.com/VizzleTF/alerse#differences-from-arc). The profile is
in `~/Library/Application Support/Alerse`, with Alerse's own bundle ID,
`io.github.vizzletf.alerse`.

A release before 0.1.8 is a different app: quit it and open Alerse, whose first start
moves its profile to `~/Library/Application Support/Alerse`, then drag the old app to the
Trash. See [Name](https://github.com/VizzleTF/alerse/blob/main/docs/design.md#name).

![Alerse on macOS: the Personal Space with pinned items, a Reading folder and favorites](https://raw.githubusercontent.com/VizzleTF/alerse/main/docs/images/sidebar.png)

## Install

1. Download `alerse_<version>_macos_arm64.dmg` from
   [Releases](https://github.com/VizzleTF/alerse-mac/releases).
2. Open it and drag Alerse to Applications.
3. Remove the quarantine flag. The app is signed without an Apple certificate, so macOS
   otherwise reports it as damaged:
   ```sh
   xattr -dr com.apple.quarantine /Applications/Alerse.app
   ```
4. Open Alerse. To sync with your other devices, choose Sync in the app menu (the logo
   at the top of the sidebar).

Updates do not install themselves: download the new dmg and repeat steps 2–3. When a
newer release is out, the Alerse menu of the menu bar shows Update Available..., which
opens its page; it counts pre-releases too, since every macOS build is one for now.
Import from Another Browser is in the app menu from 0.1.7.

## Use with Claude

The app carries `alerse-mcp`, the stdio bridge to Alerse's built-in MCP server
([ADR-0004](https://github.com/VizzleTF/alerse/blob/main/docs/adr/0004-agent-mcp.md)).

1. Turn on Agents in Alerse's settings (General) and restart Alerse.
2. Register it in Claude Code:
   ```sh
   claude mcp add -s user alerse -- /Applications/Alerse.app/Contents/MacOS/alerse-mcp
   ```
   For Claude Desktop, add it to `claude_desktop_config.json`:
   ```json
   { "mcpServers": { "alerse": { "command": "/Applications/Alerse.app/Contents/MacOS/alerse-mcp" } } }
   ```
3. The first tool call shows a dialog in Alerse asking to allow the client.

`alerse-mcp` starts Alerse in the background when it is not running.

## Build from source

### Requirements

- Apple Silicon Mac, about 150 GB of free disk space
- Xcode, and the Command Line Tools with macOS SDK 26.5
  (`/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk`)
- `brew install python@3.13 ninja coreutils readline node esbuild typescript go`
- `/opt/homebrew/bin/python3.13 -m pip install --break-system-packages PySocks httplib2`
- `xcodebuild -downloadComponent MetalToolchain`

### Build

```sh
git clone --recurse-submodules https://github.com/VizzleTF/alerse-mac.git
cd alerse-mac
python3 build.py --fast arm64
```

The browser is `ungoogled-chromium-macos/build/src/out/Default/Alerse.app`. A first
`--fast` build takes about 5 hours on an M1 Max; without `--fast` it is an official,
optimized build (ThinLTO and PGO) and takes longer. `--fast` builds without LTO, PGO,
debug symbols, precompiled headers and Chromium's field trial testing config.

`build.py` adds the Alerse patches, `alerse/flags.gn` and the branding files to
ungoogled-chromium-macos, runs its `build.sh` with ad-hoc signing and Python 3.13, and
restores the submodule afterwards. Other arguments go to `build.sh`.

### Release build next to a `--fast` tree

0.1.7 was built in the `--fast` tree's sources, in a second output directory with the
release flags: `out/Release/args.gn` is `out/Default/args.gn` without the `--fast`
block, with `mac_sdk_path = "//out/Release/sdk/selected_macos_sdk"` (a link to SDK
26.5). `gn gen out/Release`, then `ninja -C out/Release -j 10 chrome` took about
4 hours on an M1 Max (54,359 steps).

### Package

```sh
./package.sh v0.1.8                      # out/Default
OUT_DIR=out/Release ./package.sh v0.1.8  # an official build in out/Release
```

Builds `alerse/tools/alerse-mcp` with Go into `Alerse.app/Contents/MacOS/alerse-mcp`,
signs the app and writes
`ungoogled-chromium-macos/build/alerse_v0.1.8_macos_arm64.dmg`. The bundles keep the
hardened runtime, but without a Developer ID library validation would reject the
framework (the Team IDs differ), so they are signed without the `library` option and
with the `disable-library-validation` entitlement. The app is not notarized.
`package.sh` stops if Chromium's signing script changes upstream.

**Sign with the build Mac's own identity**, made once:

```sh
./signing-identity.sh          # "Alerse Self-Signed" in ~/.alerse-signing
./signing-identity.sh export   # a base64 PKCS#12 backup, with the private key
```

With it, `package.sh` signs with that certificate instead of ad hoc. macOS ties a
keychain item's "Always Allow" to the signing certificate, so users allow Alerse's
access to "Chromium Safe Storage" once and keep it across updates. Ad hoc signatures
change with every build, and macOS asked for the login password after each update.
Keep the identity and a backup of it: a release signed with a new one asks once more.
Without it, `package.sh` signs ad hoc as before.

### Resume or rebuild

| Situation | Command |
|---|---|
| The build stopped after the sources were patched | `./resume.sh` (no patching; `NINJA_JOBS` sets the parallel jobs, 10 by default) |
| Rebuild after changing a source file | `./resume.sh` |

## Common build errors

| Error | Cause | Fix |
|---|---|---|
| `could not load TAPI file ... unknown target` while linking `bindgen` | Chromium 156's linker cannot read macOS SDK 27 | Install SDK 26.5 with the Command Line Tools; `build.py` and `resume.sh` pick it |
| `missing 'export module' declaration` in `precompile.h` | Precompiled headers in a non-official build | `--fast` turns them off; add `enable_precompiled_headers=false` to `args.gn` otherwise |

## Where each release comes from

A tag pins two submodules, but from 0.1.7 on they are not the exact source of the
release: the core submodule (`arcomium` up to 0.1.9, then `alerse`) names the core commit whose changes the release carries,
and that commit's series is for Chromium 157, which does not apply to the 156 base the
other submodule pins. Every release is built on the build Mac in one Chromium 156 tree,
`ungoogled-chromium-macos/build/src`, made by `build.py` from
ungoogled-chromium-macos 31f0175 (156.0.8078.79) and the core's 156 series (the
`chromium-156` branch); the core's later changes were applied to that tree by hand, as
patches that apply to 156 as they are or rebased for it, and Alerse's own files were
copied over it. The tree is then built and packaged as in
[Making a release](https://github.com/VizzleTF/alerse/blob/main/docs/releasing.md#3-macos-alerse-mac).

| Releases | Base | Core changes in the build | Tree |
|---|---|---|---|
| v156.0.8078.79-1 to -32, 0.1.0 | ungoogled-chromium-macos 31f0175 | The `arcomium` submodule at the tag, a 156 series that applies as it is | `build.py` output, `--fast` |
| 0.1.7 to 0.1.24 | ungoogled-chromium-macos 31f0175 | The core submodule at the tag, applied by hand on the 156 series | The hand-kept 156 tree, official build in `out/Release` |

`git ls-tree vX.Y.Z` shows a tag's two commits. The hand-made changes in the 156 tree
are not published, so 0.1.7 to 0.1.24 cannot be rebuilt from this repository alone.
Once ungoogled-chromium-macos is on 157, `build.py` builds the core series at the tag
as it is, and a tag is again the whole source of its release.

## Change the patches

Patches live in the `alerse` submodule; see
[Writing and refreshing patches](https://github.com/VizzleTF/alerse/blob/main/docs/patching.md).

## License

BSD-3-Clause.
