This document defines requirements specific for Entra components under `src/Entra`.

## Contents <!-- omit from toc -->

- [Terminology](#terminology)
- [A. Module Categories](#a-module-categories)
- [B. Module Paths](#b-module-paths)
- [C. Outputs](#c-outputs)

## Terminology

- **Entra application modules**: modules under `src/Entra/applications`.

## A. Module Categories

R2A010 - Microsoft Graph-driven Entra application artifacts MUST use Entra application modules.

## B. Module Paths

Path templates:

- `src/Entra/applications/{name}.bicep`

## C. Outputs

R2C010 - Entra application modules MAY output application password credentials returned by Microsoft Graph during creation.
