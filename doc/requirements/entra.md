This document defines requirements specific for Entra components under `src/Entra`.

## Contents <!-- omit from toc -->

- [Module Categories](#module-categories)
- [Module Paths](#module-paths)
- [Outputs](#outputs)

## Module Categories

RE010 - Microsoft Graph-driven Entra application artifacts MUST use Entra application modules.

## Module Paths

Path templates:

- `src/Entra/applications/{name}.bicep`

## Outputs

RE020 - Entra application modules MAY output application password credentials returned by Microsoft Graph during creation.
