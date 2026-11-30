# Manifest Reference

This repository validates `src/*/image.yml` against the packaged `image-kit` [v2 schema](../vendor/image-kit/src/image_kit/schemas/image.schema.json) with no local schema copy. See the shared [manifest reference](../vendor/image-kit/docs/manifest-reference.md) for every generic field.

## Local Policy Checks (`tools/check_repository.py`)

In addition to `image-kit` schema and dependency validation, this repository enforces:

- **Explicit runtime & mirror:** Every variant must declare `mirror` (`upstream` or `aliyun`) and `runtime.ssh.mode` (`disabled`, `key-only`, or `password`).
- **Account arguments:** `DEFAULT_USER`, `DEFAULT_UID`, `DEFAULT_GID`, and `DEFAULT_GROUPS` must follow Linux naming rules (`DEFAULT_UID`/`DEFAULT_GID`/`DEFAULT_GROUPS` are omitted/empty when `DEFAULT_USER=root` and required for non-root accounts).
- **Auto-derived inputs:** `image-kit` automatically extracts non-`--from` `COPY` sources from each `Dockerfile` and merges `tests[].library` into `tests[].inputs`. Top-level `inputs` in `image.yml` is optional and only needed for extra non-`COPY` files.
- **Documentation layout:** Root `README`, `CONTRIBUTING`, and per-family `README` files must be bilingual (`*.md` and `*_zh.md`); `docs/` must remain English-only.

Run `python -m tools.check_repository` from the repository root to validate both schema v2 and all local policies.
