# rojo-template

A starter for Roblox games built with [Rojo](https://rojo.space). It includes:

- [Bootstrapper](https://github.com/LDGerrits/Bootstrapper) to load services and run their `:init` and `:start`
- [DataServiceTyped](https://github.com/leifstout/dataServiceTyped) for saved, replicated player data
- [Networker](https://github.com/leifstout/networker) for client-server calls
- [Vide](https://github.com/centau/vide) for UI

## Setup

You need [Rokit](https://github.com/rojo-rbx/rokit), Roblox Studio and the Rojo Studio plugin.

```
rokit install
pesde install
rojo serve places/main/default.project.json
```

Then open a development place in Studio, connect from the Rojo plugin and press Play. The output should show the example service's messages, and a credits label should appear at the top right.

Run `pesde install` again whenever `pesde.toml` changes, and `rokit install` whenever `rokit.toml` changes. Packages go to `roblox_packages` (`ReplicatedStorage.Packages`) and `roblox_server_packages` (`ServerScriptService.Packages`).

### Starting a new game from this template

- Rename the package in `pesde.toml` (then run `pesde install`) and the project in `places/main/default.project.json`.
- Set `ExperienceName` and `DataStoreName` in `shared/Modules/Config/Constants.luau`.
- Replace the example profile in `Types.luau` and `Schema.luau`, and the credits label in `UIService.luau`.

## Structure

Code used by every place is at the repo root. Each place in the experience is a folder under `places/` with its own `default.project.json` and `src/`.

| Folder | In Studio | Contains |
| --- | --- | --- |
| `init/` | `ServerScriptService.Server`, `StarterPlayerScripts.Client` | The one server script and one client script |
| `server/` | `ServerScriptService.SharedServer` | Server-only code for every place |
| `client/` | `ReplicatedStorage.SharedClient` | Client-only code for every place |
| `shared/` | `ReplicatedStorage.Shared` | Modules, assets and types for server and client, in every place |
| `places/<place>/src/server/` | `ServerScriptService` | Server-only code for one place |
| `places/<place>/src/client/` | `ReplicatedStorage.Client` | Client-only code for one place |
| `places/<place>/src/shared/` | `ReplicatedStorage.PlaceShared` | Modules and assets for one place |
| `places/<place>/src/workspace/` | `Workspace` | Objects added through code |

The `server/` and `client/` folders each have `Services/` and `Classes/`. In the root ones, `Services/` is split into `Core/` (reusable across games) and `Game/` (specific to this one).

`src/workspace/` syncs into Workspace and keeps other objects built in Studio.

## Services

A service is a ModuleScript that returns a table, placed directly in one of these folders (not in a subfolder). It is picked up automatically.

- `server/Services/Core` or `Game` (and the `client/` equivalents): runs in every place.
- `places/<place>/src/server/Services` (and `client`): runs in that place only.

`:init` and `:start` are both optional. Every `:init` runs first, one at a time: shared `Core`, shared `Game`, then the place's own, each A-Z. Then each `:start` runs in its own thread.

See `ExampleServiceServer` and `ExampleServiceClient` for a client-to-server call.

Modules in `shared/` are not loaded automatically. Services require them when needed. Clients can read them, so keep secrets in `server/`.

## Player data

`DataService` loads profiles on the server. Usage is documented at the top of `shared/Modules/Data/Data.luau`. In Studio, a mock store is used (`UseMockStoreInStudio`), so nothing is saved for real.

A new field only needs a default in `Schema.template` and its type in `Types.luau`. To rename or reshape existing data, also bump `CURRENT_VERSION` and add a step in `Migrations.luau`.

## Checks

A change is done when these pass for each place it touches. Run them from the repo root.

```
lune run scripts/test --build-only
rojo sourcemap places/main/test.project.json -o sourcemap.json --absolute
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions:@roblox=globalTypes.None.d.luau --ignore="**/roblox_packages/**" --ignore="**/roblox_server_packages/**" places/main/src server client shared init tests
selene places server client shared init tests scripts
stylua --check places server client shared init tests scripts
```

The sourcemap needs `--absolute` because Rojo otherwise writes paths relative to the place folder, while `luau-lsp` reads them from the repo root.

Before the first `luau-lsp` run, download Roblox's types (repeat to pick up new engine APIs):

```
curl -L -o globalTypes.None.d.luau https://luau-lsp.pages.dev/type-definitions/globalTypes.None.d.luau
```

## Tests and CI

`.github/workflows/ci.yml` runs on pull requests and on pushes to `main`. It installs the tools and packages, builds and type checks every folder in `places/`, lints, checks formatting and runs the tests.

Tests live in `tests/`. A file named `*.spec.luau` returns a table of named functions, and a test fails if its function errors. `Smoke.spec` requires every one of our modules, which catches broken `require` paths. The tests are not part of the game you publish.

Tests run on Roblox's servers through [Open Cloud Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution). Scripts don't start on their own there, so tests only run what they `require`. Until the setup below is done, CI skips this step with a warning.

### Setting up the Roblox tests

1. Create a **separate experience** just for CI, so tests can never touch real player data. Add one place per folder in `places/`.
2. In `places.json`, set `universes.ci` to that experience's universe id and each `places.<name>.ci` to a place id. These places are overwritten on every run.
3. In the [Creator Dashboard](https://create.roblox.com/dashboard/credentials), create an API key limited to that experience, with `universe-places` (write) and `universe.place.luau-execution-session` (write).
4. In GitHub, add the key as an Actions secret named `ROBLOX_API_KEY`. Never commit it.

To run the tests from your machine, set `ROBLOX_API_KEY` in your terminal and run `lune run scripts/test`. Pull requests from forks don't get the secret, so their tests are skipped.

## Places and publishing

Publishing is manual for now: sync the code into the real place with Rojo, then use **File > Publish to Roblox**. Don't publish a built `.rbxl` over a real place, because it has no map.

`places.json` records universe and place ids. Only the `ci` ids are read today. The ids the game itself uses for teleports go in `shared/Modules/Config/Places.luau`.

### Automated publishing (not built yet)

The plan for later, using the `staging` and `production` ids in `places.json`:

1. Run it only after CI passes: staging on merge to `main`, production by manual approval (a GitHub environment with required reviewers).
2. Use a separate API key from the test key, stored in that environment.
3. Upload with the [place publishing API](https://create.roblox.com/docs/cloud/guides/usage-place-publishing), saving to staging first.

Decide where the map lives before building it, because uploading a place file replaces the whole place:

| Map lives in | How publishing would work | Trade-off |
| --- | --- | --- |
| Studio | Keep publishing manually | Simplest, no automatic deploys |
| Studio | Download the live place, swap in the new code, upload | Keeps the workflow, but needs a custom script and careful testing |
| Repo, as `.rbxm` files | Build and upload | Reproducible, but map changes must be exported and are hard to merge |

### Adding a place

1. Copy `places/main` to `places/<name>`.
2. Change `name` in its `default.project.json`.
3. Delete anything in its `src/` that only `main` needs.
4. Add it to `places.json` (including a `ci` test place) and `shared/Modules/Config/Places.luau`.
5. Run `rojo serve places/<name>/default.project.json` while the matching Studio place is open.

The VS Code sourcemap command in `.vscode/settings.json` points at `main`, so change it while working on another place. When checking another place, replace `main` in the commands above.

## TODO

- [ ] Automated publishing (see [Places and publishing](#places-and-publishing))
