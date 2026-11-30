This document defines Foundation conventions for requirement terminology, identifiers, conformance, and compatibility.
It also introduces the Foundation requirement documents.
The requirements implement the [Foundation Decisions](decisions.md).

## Contents <!-- omit from toc -->

- [Requirement Documents](#requirement-documents)
- [Conformance](#conformance)
	- [Normative Language](#normative-language)
	- [Requirement Identifiers](#requirement-identifiers)
	- [Terminology](#terminology)
		- [Shared Terminology](#shared-terminology)
		- [Azure Terminology](#azure-terminology)
		- [Entra Terminology](#entra-terminology)
	- [Applicable Requirements](#applicable-requirements)
	- [Module-Specific Requirements](#module-specific-requirements)
	- [Rule Suppressions](#rule-suppressions)
- [Compatibility](#compatibility)

## Requirement Documents

- [General Requirements](requirements/general.md): requirements for all Foundation components.
- [Azure Requirements](requirements/azure.md): additional requirements for Azure components.
- [Entra Requirements](requirements/entra.md): additional requirements for Entra components.

## Conformance

### Normative Language

In this document and the Foundation requirement documents, the key words MUST, MUST NOT, REQUIRED, SHOULD, SHOULD NOT, MAY, and OPTIONAL have the meanings defined in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) only when written in uppercase.

### Requirement Identifiers

- Identifiers use the format `R<scope><number><suffix>`.
- The scope is `0` for general requirements, `A` for Azure, and `E` for Entra.
- Each scope has its own two-digit sequence starting at `01`.
- An independent requirement uses the suffix `0`, for example `R0010`, `RA010`, or `RE010`.
- A normative clarification uses a letter suffix and the same scope and number as its main requirement, for example `R001A` or `R001B`.
- A clarification MUST NOT expand the applicability of its main requirement.
- An independent requirement, including one with broader applicability, MUST have its own number.
- Identifiers are assigned to independently verifiable requirements and their normative clarifications.
- Guidance is unnumbered and MAY use the same normative keywords.
- When inserting a requirement, update subsequent identifiers and references as needed.

### Terminology

Azure and Microsoft Entra terminology follows Microsoft documentation.

#### Shared Terminology

- **Foundation requirements**: the general requirements and the applicable platform requirements.
- **Top-level resource type**: a resource type with no parent resource type.
- **Child resource type**: a resource type nested under another resource type.
- **Parent resource**: the immediate resource that owns a child resource.
- **Primary resource type**: the resource type targeted by a module; either top-level or child.
- **Security setting**: a setting governing authentication, authorization, network access, transport protection, encryption at rest, cross-tenant access, or data protection such as retention and deletion protection.

#### Azure Terminology

- **Azure library modules**: modules under `src/Azure/library`.
- **Azure resource modules**: modules under `src/Azure/resources`.
- **Azure spec modules**: modules under `src/Azure/specs`.
- **Azure pattern modules**: modules under `src/Azure/patterns`.

#### Entra Terminology

- **Entra application modules**: modules under `src/Entra/applications`.

### Applicable Requirements

Requirements apply to all Foundation components unless explicitly limited by platform, module category, or condition.

Whether omission permits access is evaluated for each access control using both module and platform defaults, independently of other access controls.

The applicable requirement set combines the general requirements with the requirements for the component's platform.

All Bicep files MUST satisfy every Foundation requirement applicable to their category and contents.

Applicable requirements MUST be satisfied together.

Exceptions MUST be explicitly permitted by the requirement they qualify.

Requirements for provisioned or configured resources MUST also be satisfied when those resources are managed through composed modules.

All Foundation components MUST satisfy the [General Requirements](requirements/general.md).

Azure components MUST also satisfy the [Azure Requirements](requirements/azure.md).

Entra components MUST also satisfy the [Entra Requirements](requirements/entra.md).

### Module-Specific Requirements

Modules MAY define additional module-specific requirements.

Module-specific requirements MUST NOT weaken or contradict applicable Foundation requirements.

Modules MUST implement their documented module-specific requirements.

### Rule Suppressions

Linter suppressions MUST NOT authorize capabilities prohibited by applicable Foundation requirements.

## Compatibility

Consumers MUST treat every new Foundation version as potentially breaking.

Foundation updates MAY introduce breaking changes when removing deprecated or unsupported configurations or strengthening security controls.
