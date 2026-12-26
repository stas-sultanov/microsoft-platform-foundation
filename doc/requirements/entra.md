This document defines requirements specific for Entra components under `src/Entra`.

## Contents <!-- omit from toc -->

- [Terminology](#terminology)
- [A. Module Categories](#a-module-categories)
- [B. Module Paths](#b-module-paths)
- [C. Module Outputs](#c-module-outputs)

## Terminology

- **Entra application modules**: modules under `src/Entra/applications`.

## A. Module Categories

R2A010 - Microsoft Graph-driven Entra application artifacts MUST use Entra application modules.

## B. Module Paths

Path templates:

- `src/Entra/applications/{name}.bicep`

## C. Module Outputs

R2C010 - Modules MUST NOT output secrets, passwords, or authentication keys, except for application password credentials returned by Microsoft Graph to an Entra application module during application creation.

R2C01A - Any output containing those credentials MUST be marked `@secure()`.
