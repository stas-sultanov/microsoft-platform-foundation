# Tools

PowerShell scripts for formatting, validating, and publishing the Bicep modules in `src`.

## Requirements

- PowerShell 7.0 or later.
- For formatting, building, or publishing: Azure CLI with the Bicep CLI version listed in [Bicep Compatibility](../readme.md#bicep-compatibility). These scripts call `az bicep`, not a standalone `bicep` executable.
- Examples assume the repository root as the working directory.

## Scripts

| Script                                       | Purpose                                    | Side effects                            |
| -------------------------------------------- | ------------------------------------------ | --------------------------------------- |
| [Format.ps1](Format.ps1)                     | Format Bicep files.                        | Rewrites files.                         |
| [Sync-ApiVersions.ps1](Sync-ApiVersions.ps1) | Verify or align resource API versions.     | Rewrites files with `-RunMode Replace`. |
| [Build.ps1](Build.ps1)                       | Compile Bicep files and run linter checks. | None.                                   |
| [Publish.ps1](Publish.ps1)                   | Publish modules to an OCI registry.        | Pushes artifacts to a registry.         |

Do not use [Common.psm1](Common.psm1) directly; it contains helpers shared by the scripts.

## Common Behavior

- `-SourceRoot` is optional and defaults to `src`.
- `-Files` is supported only by `Format.ps1` and `Build.ps1`. It accepts one or more `.bicep` paths relative to `-SourceRoot`, such as `'Azure/resources/library.bicep'`. Absolute paths and paths outside `-SourceRoot` are rejected. If `-Files` is omitted, all `.bicep` files under `-SourceRoot` are processed.
- Processing continues after a file fails.
- Each step prints `[NNNN] SUCCESS <message>` or `[NNNN] FAIL <message>`. Bicep CLI output is printed only after `FAIL` lines.
- Exit code `0` indicates success; `1` indicates failure.

## Format.ps1

Formats files in place with `az bicep format` and the settings in [bicepconfig.json](../src/bicepconfig.json).

```powershell
./tools/Format.ps1 -Files 'Azure/resources/KeyVault/vaults/Standard.bicep'
```

## Sync-ApiVersions.ps1

Enforces API-version consistency for each full resource type by default, or for each provider namespace with `-GroupBy Namespace`. Always scans all files under `-SourceRoot`. This script checks consistency among versions already present in the source tree; it does not check the latest versions published by Microsoft or validate preview justifications.

```powershell
./tools/Sync-ApiVersions.ps1                                     # Verify: report mismatches; exit 1 if any.
./tools/Sync-ApiVersions.ps1 -RunMode Replace                    # Replace mismatched versions in place.
./tools/Sync-ApiVersions.ps1 -GroupBy Namespace # Require one version per provider namespace.
```

Rules:

- A reference is any text matching `<Namespace>/<type>[/<childType>...]@YYYY-MM-DD[-preview]`, including text in comments. The match does not require the version to end there: `@2025-01-01-beta` is matched as `@2025-01-01`. Versions without a date, such as `Microsoft.Graph/applications@beta`, are ignored.
- With `-GroupBy Resource` (the default), each full type, such as `Microsoft.KeyVault/vaults` or `Microsoft.KeyVault/vaults/secrets`, is a separate group. With `-GroupBy Namespace`, all types in `Microsoft.KeyVault` share a group.
- The expected version of a group is its newest preview version if it has any; otherwise, its newest stable version. Only versions already present under `-SourceRoot` are considered.
- To change a group's version, set one reference to the target version and run `-RunMode Replace` with the desired grouping. This works only if the target becomes the expected version. Otherwise, such as when moving from preview to stable, update every reference in the group manually.

## Build.ps1

Compiles files with `az bicep build --stdout` to detect compiler errors and linter errors configured in [bicepconfig.json](../src/bicepconfig.json). Writes no files.

```powershell
./tools/Build.ps1 -Files 'Azure/resources/library.bicep', 'Entra/applications/Password.bicep'
```

Build changed files, files changed by `Sync-ApiVersions.ps1`, and their affected consumers, as defined in [Verification](../doc/requirements/general.md#k-verification). Omit `-Files` only for a full build.

## Publish.ps1

Publishes every `.bicep` file under `-SourceRoot` as a separate module with `az bicep publish --with-source`. Run only when a release is explicitly requested.

- `-Registry` (required): lowercase `host[:port][/path]`, such as `ghcr.io/owner/repo`.
- `-Version` (required): `MAJOR.MINOR.PATCH` with an optional prerelease suffix, such as `1.2.3-beta.1`. Build metadata is not allowed.
- Target: `br:<Registry>/<artifact>:<Version>`, where `<artifact>` is the lowercase path relative to `-SourceRoot`, without `.bicep` and without a trailing `main` segment. For example, `Azure/resources/Sql/servers/main.bicep` becomes `azure/resources/sql/servers`.
- If two files produce the same artifact, the script fails before publishing.
- Publishing requires push access to the registry. Use `-WhatIf` to check the generated targets and detect artifact-name collisions without publishing; it does not verify registry acceptance.

```powershell
./tools/Publish.ps1 -Registry 'ghcr.io/owner/repo' -Version '1.2.3' -WhatIf
```

## Change Workflow

After creating or changing Bicep files, run:

1. `./tools/Format.ps1 -Files <changed files>`
2. `./tools/Sync-ApiVersions.ps1 -RunMode Replace`
3. `./tools/Build.ps1 -Files <changed files, files changed in step 2, and affected consumers>`
