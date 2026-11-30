# CLI Reference

This repository uses the commit-pinned `vendor/image-kit` CLI (`image-kit` / `python -m image_kit`). For the full engine contract, see the shared [CLI reference](../vendor/image-kit/docs/cli-reference.md) and [v2 migration guide](../vendor/image-kit/docs/migration-v2.md).

## Setup

```bash
git submodule update --init --recursive
uv sync --locked --extra dev
source .venv/bin/activate
```

## Common Commands

| Command | Purpose |
| --- | --- |
| `python -m tools.check_repository` | Validate `image-kit` schema v2 plus local account, runtime, mirror, and bilingual doc policies. |
| `image-kit validate` | Schema and dependency graph validation only. |
| `image-kit list` | List all `name/variant` targets and supported platforms. |
| `image-kit build <target \| --all>` | One-command local plan, native Buildx load, and smoke test (infers host platform, owner, and Git revision; supports `--dry-run` and `--no-test`). |
| `image-kit plan` / `bake` / `build-test` / `test` / `collect` / `merge` / `release` | Explicit CI pipeline stages. |
