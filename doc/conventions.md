This document defines Foundation conventions for requirement terminology, identifiers, conformance, and compatibility.
It also introduces the Foundation requirement documents.
The requirements implement the [Foundation Decisions](decisions.md).

## Contents <!-- omit from toc -->

- [Requirement Documents](#requirement-documents)
- [Conformance](#conformance)
	- [Terminology](#terminology)
	- [Normative Language](#normative-language)
	- [Applicable Requirements](#applicable-requirements)
	- [Module-Specific Requirements](#module-specific-requirements)
	- [Rule Suppressions](#rule-suppressions)
- [Requirement Identifiers](#requirement-identifiers)
- [Compatibility](#compatibility)

## Requirement Documents

- [General Requirements](requirements/general.md): requirements for all Foundation components.
- [Azure Requirements](requirements/azure.md): additional requirements for Azure components.
- [Entra Requirements](requirements/entra.md): additional requirements for Entra components.

## Conformance

### Terminology

Microsoft Azure and Microsoft Entra terminology follows Microsoft documentation.

The Foundation uses the following ARM and Bicep terms as Microsoft uses them: [**Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/resource-declaration), [**Top-level Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/child-resource-name-type), [**Parent Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/child-resource-name-type), [**Child Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/child-resource-name-type), [**Extension Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/scope-extension-resources), [**Existing Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/existing-resource), and [**Nested Resource**](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/child-resource-name-type#within-parent-resource).

Foundation terms specific to a platform are defined in the [Azure requirements](requirements/azure.md#terminology) and [Entra requirements](requirements/entra.md#terminology).

- **Foundation requirements**: the general requirements and the applicable platform requirements.
- **Primary resource type**: the resource type targeted by a module; either top-level or child.
- **Security setting**: a setting governing authentication, authorization, network access, transport protection, encryption at rest, cross-tenant access, or data protection such as retention and deletion protection.

### Normative Language

In this document and the Foundation requirement documents, the key words MUST, MUST NOT, REQUIRED, SHOULD, SHOULD NOT, MAY, and OPTIONAL have the meanings defined in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) only when written in uppercase.

### Applicable Requirements

Requirements apply to all Foundation components unless explicitly limited by platform, module category, or condition.

All Foundation components MUST satisfy the General Requirements. Azure components MUST also satisfy the Azure Requirements; Entra components MUST also satisfy the Entra Requirements.

All Bicep files MUST satisfy every Foundation requirement applicable to their category and contents.

Applicable requirements MUST be satisfied together.

Exceptions MUST be explicitly permitted by the requirement they qualify.

Requirements for provisioned or configured resources MUST also be satisfied when those resources are managed through composed modules.

### Module-Specific Requirements

Modules MAY define additional module-specific requirements.

Module-specific requirements MUST NOT weaken or contradict applicable Foundation requirements.

Modules MUST implement their documented module-specific requirements.

### Rule Suppressions

Linter suppressions MUST NOT authorize capabilities prohibited by applicable Foundation requirements.

## Requirement Identifiers

- Independently verifiable requirements and their normative clarifications MUST have identifiers.
- Identifiers MUST use the format `R<scope><category><subcategory><number><suffix>`.
- The scope MUST be `0` for general requirements, `1` for Azure, or `2` for Entra.
- Each category MUST have a unique letter from `A` to `Z` within its requirement document.
- The category letter MUST be shown in its section heading.
- Each subsection within a category MUST have a unique subcategory digit from `1` to `9` shown in its heading.
- Requirements directly under a category, outside its subsections, MUST use subcategory `0`.
- An independent requirement MUST use a number from `1` to `9` and the suffix `0`, such as `R0D110`.
- The first assigned independent requirement in each scope, category, and subcategory MUST use `1`; each subsequently assigned independent requirement MUST use the number after the highest previously assigned number in that scope, category, and subcategory.
- A clarification MUST specify or constrain its main requirement and MUST NOT expand its applicability.
- A clarification MUST use the same scope, category, subcategory, and number as its main requirement and a suffix from `A` to `Z`, such as `R0D11A`.
- The first assigned clarification of a requirement MUST use `A`; each subsequently assigned clarification MUST use the letter after the highest suffix previously assigned to that requirement.

## Compatibility

Consumers MUST treat every new Foundation version as potentially breaking.

Foundation updates MAY introduce breaking changes when removing deprecated or unsupported configurations or strengthening security controls.
