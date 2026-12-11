# ERA-LIFE Community

An independently maintained life simulator based on the reconstructed [Browleytheboi/Era-Life-Community](https://github.com/Browleytheboi/Era-Life-Community) project. Original and community contributor history, credits, and the existing license are preserved. See [the reconstruction notes](project/README-RECONSTRUCTION.md) for its history and known gameplay issues.

This repository became standalone on GitHub on 2026-09-28. Its URL, development
branches, and published releases are unchanged. The original project remains
available through the `upstream` Git remote for deliberate imports.

**Start here:** `main` is the current desktop and browser game, and the default for new tasks.
`portrait` is the phone version. See [branch workflow](docs/BRANCHES.md) for the
two checkouts and temporary task branches. Browser builds use the same `main`
checkout; see [the Web guide](docs/WEB.md) for build and preview commands.

Packaged desktop builds belong under [this project's Releases](https://github.com/miikaTheCoder/Era-Life-Community/releases). The first desktop version is an alpha; Windows and macOS packages still need native playtesting.

Desktop Narrative and Household entry flows are now connected to the simulation.
See [desktop gameplay and validation](docs/DESKTOP-GAMEPLAY.md) for how to play,
the entry/save repairs, repeatable checks, and remaining limitations.
The desktop [Age Up input repair](docs/AGE-UP-INPUT.md) preserves held mouse and
keyboard actions during navigation refreshes. The subsequent
[live display repair](docs/LIVE-DISPLAY.md) keeps the diary and balance current
after Continue, Age Up and family choices.

The desktop game includes the dark life-journal interface. See
[UI design and validation](docs/NEW-UI.md) for layout, implementation, and checks.

The first **Life Stories & Legacies** content release adds six branching stories
with recurring characters, delayed consequences, and inherited family history.
They appear in Pending Situations during ordinary lives. See
[Life Stories](docs/LIFE-STORIES.md) for eligibility, authoring, and validation.

**Shared Lives** adds a family-business saga and its inherited sequel: 16 chapters,
46 responses, a recurring ensemble, real company reserves, and ownership that
passes between generations. See [Shared Lives](docs/SHARED-LIVES.md).

**Living Households** adds a recurring family care story and an inherited memory
on the desktop branch: 11 chapters and 30 responses about work, practical help,
relationships and boundaries. See [Living Households](docs/LIVING-HOUSEHOLDS.md).
The Portrait port remains separate work under R06.

Both permanent branches include repairs for cold Continue, business bank
restoration, and Portrait's saved-life button. See [cold-restore validation](docs/COLD-RESTORE.md)
for tested source commits, preserved fixtures, and device limitations.

See the [roadmap](ROADMAP.md) for the essential work queue, completion criteria,
and the next bounded task. Reliability and a complete life come before more content.

## Making friends at school

In a child-led life, ordinary Age Up now applies the existing guardian school
plan when school begins. Open **School > Social**, choose a classmate's profile,
and select **Befriend**. They can accept or refuse. An accepted childhood
friendship can begin **The Promise at the Gate** in Pending Situations; later
chapters remember the same person. School plans, attendance and known classmates
are retained through Save/Continue. When you control the parent, their school
choice remains yours. Education availability still follows the world's rules.

School-year diary entries include the attendance and incidents that actually
happened, alongside other personal events. The annual summary does not reroll
school experiences or execute their consequences a second time.

## Working on the code

Agents: start with [AGENTS.md](AGENTS.md) and the
[desktop / Portrait handoff](docs/AGENT-HANDOFF.md) for current branches,
checkouts, commands, and known limitations. The dated status notes below describe
earlier milestones.

Start with [architecture and ownership](docs/ARCHITECTURE.md), then use the
[code map](docs/CODE-MAP.md) to find a script. Gameplay lives under
`project/systems/<feature>/`, shared runtime code under `project/core/`, and
panels under `project/ui/panels/<feature>/`.

```sh
python3 scripts/code_map.py crime
python3 scripts/code_map.py --symbols checkpoint restore
python3 scripts/check-structure.py
python3 scripts/test-headless.py
```

The regression runner uses Godot 4.4.1 and isolated test profiles. See the
[organization validation notes](docs/ORGANIZATION-VALIDATION.md) for the scope
and limits of the repository reorganization.

## Historical desktop milestone (2026-09-04)

The following records the September 4 milestone. Current code is on `main` and
`portrait`; use the [roadmap](ROADMAP.md) for later work and remaining gaps.

Implemented and checked:

- Crime World factions, membership/ranks, reputation, territory, rackets,
  extortion/narrative surfaces, and bounded target refresh.
- Deferred EventBus servicing with deterministic duplicate suppression and FIFO
  force-flush behavior.
- Age-up and narrative processing with immutable high-water snapshots, bounded
  yearly lanes, quiet-year diary finalization, and final-frame completion repair.
- Main-thread hydration authority with actor fingerprints, relationship-score
  protection, and bounded residency projection/retry behavior.
- Household/God Mode movement checks using one household/custody snapshot per
  movement year instead of rebuilding family contracts for every NPC.
- Household, newborn Narrative, adult Narrative, and God Mode checkpoint paths,
  including pet/relationship round-trip coverage.
- A multi-year desktop smoke harness that dismisses stale year-result cards before
  the next Age Up.

Focused Godot 4.4.1 regression tests pass. Fresh graphical smoke checks pass for
the short desktop routes. A clean 25-year certification is still pending: the
adult route advanced four years in a five-year session before the process reached
its existing resource ceiling. Native Windows and macOS gameplay has not been run
on this Linux host; their release archives are built and checksum-verified, but
remain platform-runtime checks rather than native certification.

The Omarchy/Godot startup crash diagnosis was also accounted for: restricted
headless runs use isolated writable XDG data/config/cache directories and the
pinned Godot 4.4.1 binary, avoiding the inaccessible `user://` path that caused
the null-pointer crash. No save or project data was lost by that crash.

To publish this project, follow the [desktop release checklist](docs/RELEASING.md).
It covers preserving this checkout, connecting the correct upstream, publishing source,
testing each platform, and drafting a GitHub prerelease.

Current phone development is on `portrait`; its [handoff](docs/AGENT-HANDOFF.md)
links the startup, build and device evidence. The earlier Android compatibility
work is preserved in Git history. Android APKs are not part of the desktop alpha
release.

## Build

Use **Godot 4.4.1 stable**, including matching export templates. The system Godot may be newer; the build script rejects other versions to avoid silently migrating this reconstructed project.

On Linux x86_64, install an isolated, checksum-verified toolchain and export all three desktop builds:

```sh
./scripts/setup-godot.sh   # One-time setup; downloads about 1.2 GiB.
./scripts/build.sh all
```

Setup requires Bash, curl, unzip, and sha512sum. Packaging requires tar, zip, and sha256sum. Tools, builds, and logs stay in the ignored `build/` folder; setup does not replace your system Godot. After setup, builds work offline. Use `linux`, `windows`, or `macos` instead of `all` to export one platform. If you ran setup before macOS support was added, rerun it once to install the missing `macos.zip` template.

If you already have Godot 4.4.1 and its export templates installed, skip setup:

```sh
GODOT_BIN=/absolute/path/to/godot-4.4.1 ./scripts/build.sh all
```

For the desktop browser export, install the Web templates with
`bash scripts/setup-godot.sh web`, run `bash scripts/build.sh web`, and preview
with `python3 scripts/serve-web.py`. Open `http://localhost:8060/`. See
[Web build, hosting, persistence, and validation](docs/WEB.md).

`GODOT_BIN` uses that editor's normal template locations (or the XDG directories you set). On other hosts, install [the official Godot 4.4.1 editor and templates](https://github.com/godotengine/godot-builds/releases/tag/4.4.1-stable), import `project/project.godot`, and use the included **Linux**, **Windows Desktop**, or **macOS** export preset. Create the output directory before exporting. When exporting manually, include the repository license and the notices in `third_party/godot/` with the result.

## Run

| Platform | Ready-to-copy archive | Executable after extraction |
| --- | --- | --- |
| Linux x86_64 | `build/EraLife-linux-x86_64.tar.gz` | `./EraLife.x86_64` |
| Windows x86_64 | `build/EraLife-windows-x86_64.zip` | `EraLife.exe` |
| macOS Intel / Apple Silicon | `build/EraLife-macos-universal.zip` | The included `.app` bundle |

Extract the complete archive. Linux and Windows executables need the adjacent `EraLife.pck` from the **same build**. macOS keeps its game data inside the app bundle. Godot does not need to be installed to play. The original Mobile/Vulkan renderer is unchanged; if a machine cannot run it, try launching with `--rendering-method gl_compatibility`.

Each archive includes launch instructions, license notices, and `BUILD_INFO.txt` with the source commit and whether local edits were present. `./scripts/build.sh all` also creates `build/SHA256SUMS.txt`. Final release packages should be rebuilt from a clean, committed source tree.

The Windows build is unsigned. Windows executable icon/version customization is disabled so Linux exports do not require rcedit/Wine; the game's own window icon remains included. To customize the executable later, configure rcedit in Godot and enable **Application → Modify Resources** in the Windows export preset.

The macOS ZIP contains a universal Intel/Apple Silicon app with an ad-hoc testing signature. It is **not Developer ID signed or notarized**, and downloaded builds may be blocked by Gatekeeper. Native Mac playtesting and distribution signing remain pending. See the [release checklist](docs/RELEASING.md) and [Godot macOS export guide](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_macos.html).

The presets explicitly include the release verification public key and exclude the old Discord gateway dependency tree. No online release is published by these scripts.

Desktop builds disable the inherited upstream runtime update channel through
`community/updates/allow_upstream_runtime=false`. Update this project manually from
its GitHub Releases. The existing signature verification code and public key are
unchanged; Android retains its prior update policy.

## Verification

Build logs are saved in `build/logs/`. The build script checks both Godot's exit status and reported script/import/export errors. Its commands follow [Godot's command-line export workflow](https://docs.godotengine.org/en/4.4/tutorials/editor/command_line_tutorial.html#exporting).

Initial desktop verification on 2026-08-30, before the Android adaptations: all 338 scripts imported and both original desktop exports completed without errors; both archives passed integrity checks. The Linux executable booted headless, rendered the startup cinematic through Vulkan, initialized its game state, and loaded the packaged release public key. Godot reports resources still in use during shutdown in both the original source and the exported game. Those pre-existing cleanup issues remain.

On 2026-08-31, Linux graphical creation, aging, and save/reload checks passed for the repaired desktop modes. See [desktop validation](docs/DESKTOP-GAMEPLAY.md) for coverage and limits. Windows and macOS runtime behavior and full birth-to-death gameplay are still unverified. See [Android validation](docs/ANDROID.md#validation-and-remaining-checks) for the mobile branch's separate checks and limitations.

For a Linux startup smoke test with separate save/config data:

```sh
mkdir -p build/smoke-data
XDG_DATA_HOME="$PWD/build/smoke-data" \
  ./build/linux/EraLife.x86_64 --headless --quit-after 300
```

This only checks startup. It does not validate graphics, audio output, Windows runtime compatibility, or complete gameplay. The reconstruction notes describe the pending-situation flow that still needs manual gameplay testing.
