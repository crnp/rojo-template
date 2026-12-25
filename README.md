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

| Folder                          | In Studio                                                   | Contains                                                        |
| ------------------------------- | ----------------------------------------------------------- | --------------------------------------------------------------- |
| `init/`                         | `ServerScriptService.Server`, `StarterPlayerScripts.Client` | The one server script and one client script                     |
| `server/`                       | `ServerScriptService.SharedServer`                          | Server-only code for every place                                |
| `client/`                       | `ReplicatedStorage.SharedClient`                            | Client-only code for every place                                |
| `shared/`                       | `ReplicatedStorage.Shared`                                  | Modules, assets and types for server and client, in every place |
| `places/<place>/src/server/`    | `ServerScriptService`                                       | Server-only code for one place                                  |
| `places/<place>/src/client/`    | `ReplicatedStorage.Client`                                  | Client-only code for one place                                  |
| `places/<place>/src/shared/`    | `ReplicatedStorage.PlaceShared`                             | Modules and assets for one place                                |
| `places/<place>/src/workspace/` | `Workspace`                                                 | Objects added through code                                      |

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
lune run scripts/publish staging --build-only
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

`.github/workflows/ci.yml` runs on pull requests, and before every publish. It installs the tools and packages, builds and type checks every folder in `places/`, lints, checks formatting and runs the tests.

Tests live in `tests/`. A file named `*.spec.luau` returns a table of named functions, and a test fails if its function errors. `Smoke.spec` requires every one of our modules, which catches broken `require` paths. The tests are not part of the game you publish.

Tests run on Roblox's servers through [Open Cloud Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution). Scripts don't start on their own there, so tests only run what they `require`. Until the setup below is done, CI skips this step with a warning.

### Setting up the Roblox tests

1. Create a **separate experience** just for CI, so tests can never touch real player data. Add one place per folder in `places/`.
2. In `places.json`, set `universes.ci` to that experience's universe id and each `places.<name>.ci` to a place id. These places are overwritten on every run.
3. In the [Creator Dashboard](https://create.roblox.com/dashboard/credentials), create an API key limited to that experience, with `universe-places` (write) and `universe.place.luau-execution-session` (write).
4. In GitHub, add the key as an Actions secret named `ROBLOX_API_KEY`. Never commit it.

To run the tests from your machine, set `ROBLOX_API_KEY` in your terminal and run `lune run scripts/test`. Or create an .env file containing `ROBLOX_API_KEY` and run `scripts/run-tests` script. Pull requests from forks don't get the secret, so their tests are skipped.

## Places and publishing

`places.json` records the `ci`, `staging` and `production` ids. The ids the game itself uses for teleports go in `shared/Modules/Config/Places.luau`.

Pushing to `main` publishes to staging once the checks pass. For production, go to **Actions > Publish > Run workflow** on `main` and pick `production`.

### How publishing works

Maps are built in Studio, so publishing never uploads a whole place file. `scripts/publish.luau` builds only the code, then a task on Roblox's servers loads the latest version of the place, swaps the code in and saves it.

- Folders mapped by the project (`Shared`, `SharedServer`, `Client` and so on) are replaced completely. Don't keep Studio-only objects inside them.
- Things from `src/server` and `src/workspace` are merged into `ServerScriptService` and `Workspace`, replacing objects with the same name. Deleting a file removes its object on the next publish. Everything else is left alone.
- `$properties` in the project file are not published. Set them in Studio.
- Objects built in Studio stay out of Git unless you save them as files.

### Setting up publishing

1. Create separate staging and production experiences, and add their ids to `places.json`. Each needs its own copy of the map.
2. In each place, turn on **Allow place to be updated using Save Place API** (the place's Permissions page in the Creator Dashboard).
3. Create one API key per environment, limited to that experience, with `universe.place.luau-execution-session` (read and write).
4. In GitHub, create environments named `staging` and `production`, each with its key as the secret `ROBLOX_PUBLISH_API_KEY`. Add required reviewers to `production` if your plan allows it.

Until a place has ids, it is skipped with a warning.

### Before you publish

- **Close Team Create.** An open session blocks the save.
- **The latest saved version is what gets published**, including unfinished building work saved to that place. Keep experiments in another place.
- **Players move to the new version as new servers start.** Restart servers from the Creator Dashboard if it can't wait.
- **Large places may fail to save.** There is a [reported bug](https://devforum.roblox.com/t/assetservicesaveplaceasync-fails-with-form-data-is-null-if-the-place-exceeds-8-mib/4859850) above roughly 8 MB. Publish from Studio if you hit it.
- **To roll back**, restore an earlier version from the place's version history.

For the first run of each environment, tick `save_only`, then open the saved version in Studio and check it. You can also run `lune run scripts/publish staging --save-only` from your machine with `ROBLOX_PUBLISH_API_KEY` set.

### Adding a place

1. Copy `places/main` to `places/<name>`.
2. Change `name` in its `default.project.json`.
3. Delete anything in its `src/` that only `main` needs.
4. Add it to `places.json` (all three environments) and `shared/Modules/Config/Places.luau`.
5. Run `rojo serve places/<name>/default.project.json` while the matching Studio place is open.

The VS Code sourcemap command in `.vscode/settings.json` points at `main`, so change it while working on another place. When checking another place, replace `main` in the commands above.
