# Versions and Releases

Ghost's version is a calendar date: `YYYY.M.N`. `N` counts that month's releases from `0`, so
the first release of December 2026 is `2026.12.0` and the next is `2026.12.1`. There are no
leading zeros (`2026.12.0`, never `2026.12.00`), so Cargo, Tauri, npm, and Debian all accept it
as a standard three-part version. Release tags are `vYYYY.M.N`.

## One Version, Many Copies

The root `pyproject.toml` is the single source of truth. `tools/version.py` syncs every other
copy and `tools/tests/test_versions.py` fails CI if any copy drifts:

- `tools/pyproject.toml` and workspace entries in `uv.lock` (`ghost`, `ghost-tools`)
- `package.json`, `apps/desktop/package.json`, `packages/client-ts/package.json`, and
  `packages/ui/package.json`
- `Cargo.toml` (`[workspace.package]`, inherited by all crates under `crates/`),
  `apps/desktop/src-tauri/Cargo.toml`, every workspace package entry in `Cargo.lock`, and
  `apps/desktop/src-tauri/tauri.conf.json`

```bash
make version                   # show current version, any drift, and next release version
make version V=next            # write next release version everywhere (fetches tags first)
make version V=2026.12.8       # write an explicit version everywhere
```

## Cutting a Release

`main` accepts changes only through pull requests passing CI, so cutting a release takes two
steps:

1. **Bump the version in a PR.** On a branch, run `make version V=next`, commit
   (`chore(release): 2026.12.8`), open a PR, and merge it once CI is green.
2. **Tag `main`.** On an up-to-date clean `main`, run `make release`. It checks that `HEAD`
   matches `origin/main`, every version copy agrees, and the tag does not already exist, then
   creates an annotated tag `vYYYY.M.N` locally without pushing. Push the tag when ready:

   ```bash
   git push origin v2026.12.8
   ```

   Pushing a `v*` tag triggers `.github/workflows/release.yml`, which:
   - Verifies the tag matches `pyproject.toml` (`tools/version.py check-tag`).
   - Builds Ghost in Blood and packs it with `blood/apps/linux/package.sh`: a `.deb` and an x86-64
     AppImage, on `ubuntu-24.04` (glibc 2.39).
   - Installs, replaces and removes the `.deb` on clean Ubuntu 24.04, Ubuntu 26.04 and Debian 13,
     and starts the AppImage on clean Arch, Fedora and openSUSE.
   - Signs both and checks the signatures against `blood/apps/linux/release.pub`, the key every
     installed Ghost trusts.
   - Generates `latest.json` (`tools/release_manifest.py`) and publishes everything as a GitHub
     Release.

3. **Verify the published release.** Confirm the assets and `latest.json` exist on GitHub
   Releases, and run `blood-ghost update` on a machine with the previous release.

`docs/whats-new.md` comes before the list of changes in the release notes, and installed Ghosts show it. Delete the
file once everybody has read it.

### Dry Run

`gh workflow run release.yml --ref <branch>` does all of that without publishing, and keeps the
files as a workflow artifact for 14 days.

## Supported Distributions

x86-64 Linux with glibc 2.38 or newer. Nothing else has to be installed; the models are inside.

- **`.deb`**: Ubuntu 24.04, Ubuntu 26.04 and Debian 13. Debian 12's glibc 2.36 is too old.
- **AppImage**: Arch, Fedora, openSUSE and others. On its first start it puts itself in the menu
  and starts at login from then on. Where FUSE is missing, `--appimage-extract-and-run` starts it.

## Nightly

`scripts/nightly-release.sh` (installed as a user systemd timer via `make nightly-install`,
removed with `make nightly-remove`, inspected with `make nightly-status`) cuts a release only
when `main` has commits ahead of the latest `v*` tag. It operates in an isolated clone
(`~/.cache/ghost-nightly/ghost`), opens a version bump PR that passes normal CI, then tags and
pushes after merge.

## The update key

Installed Ghosts read `https://github.com/detroitpro/ghost/releases/latest/download/latest.json`
once a day (`"updates": false` in `taste.json` turns that off) and install only what this key
signed. It is a minisign key without a password, made by the Rust version's tools:

- **Private key**: repository secret `TAURI_SIGNING_PRIVATE_KEY` (used only by `release.yml`,
  never printed or committed).
- **Public key**: `blood/apps/linux/release.pub`, inside every package. The Rust version has the
  same one in `tauri.conf.json`, so its installations update to this version.

To change the key:

1. Make a new pair outside the repository: `minisign -G -W -p new.pub -s new.key` (with minisign 2
   also `-E`).
2. Put `new.pub` in `release.pub` and make a release, still signed with the old key, so that
   installed Ghosts learn the new one.
3. `base64 -w0 new.key | gh secret set TAURI_SIGNING_PRIVATE_KEY`, delete `new.key`, and make the
   next release.

A Ghost built from a checkout never replaces itself.

## What Each Build Says It Is

`blood-ghost version` prints the version, or "built from the source". The rest of this page is about the
Rust version, which isn't released any more.

`ghostd version`, `GET /status`, and **Settings › Privacy & App** report `version` and
`build: { kind, commit, dirty }`:

- `dev`: checkout build (`make dev`, `make daemon`, `cargo run -p ghostd`).
- `deploy`: headless `make deploy` runtime under `~/.local/share/ghost/runtime/<commit>/`
  (`scripts/deploy.sh` writes `bin/ghost-build.json`).
- `release`: packaged `.deb` or AppImage (`scripts/sidecars.sh` writes
  `/usr/lib/heka-ghost-desktop/ghost-build.json`).

## Headless Service Deploy & Rollback

For a local systemd user service built from source:

- `make service-install` installs `infra/systemd/ghostd.service`.
- `make deploy` archives `HEAD`, builds release `ghostd`, runs `ghostd check`, and atomically
  switches the service drop-in.
- `make deploy-rollback` switches back to the previous build.
- `scripts/deploy.sh off` removes the deploy drop-in and returns control to the base unit file.
