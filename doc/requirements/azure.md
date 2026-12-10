This document defines requirements for Azure Bicep modules in `src/Azure`.
The [General Requirements](general.md) also apply.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [Terminology](#terminology)
- [A. Module Kinds](#a-module-kinds)
- [B. Module Paths](#b-module-paths)
- [C. API Versions](#c-api-versions)
- [D. Security Baseline](#d-security-baseline)
- [E. Module Interface](#e-module-interface)
	- [1. General Requirements](#1-general-requirements)
	- [2. Resource Settings](#2-resource-settings)
	- [3. Parent Resources](#3-parent-resources)
	- [4. Child Resources](#4-child-resources)
	- [5. Extension Resources](#5-extension-resources)
- [F. Diagnostic Settings](#f-diagnostic-settings)
- [G. Role Assignments](#g-role-assignments)
- [H. Outputs](#h-outputs)
- [I. Types](#i-types)
	- [1. Type Names](#1-type-names)
	- [2. Type Definitions](#2-type-definitions)
- [J. Bicep Implementation](#j-bicep-implementation)
	- [1. File Structure](#1-file-structure)
	- [2. Resource Declarations](#2-resource-declarations)
	- [3. Resource References](#3-resource-references)
- [K. Descriptions](#k-descriptions)
	- [1. Spec Descriptions](#1-spec-descriptions)
	- [2. Resource ID Descriptions](#2-resource-id-descriptions)

## Terminology

- **Target resource type**: the resource type a module targets; equivalent to its primary resource type.
- **Resource module**: a module of kind `Resource` or `ResourceSpec`.
- **Spec module**: a module of kind `ResourceSpec`.

## A. Module Kinds

R1A010 - Each Bicep module in Foundation Azure MUST have exactly one kind. The allowed kinds are `Library`, `Resource`, `ResourceSpec`, `ResourceChildCollection`, `ResourceExtension`, and `Pattern`.

R1A01A - Each module MUST declare its kind in `metadata kind`.

R1A020 - `Library` modules MUST serve only to define reusable types, functions, and variables.

R1A030 - `Resource` modules MUST provision exactly one general-purpose target resource, either a top-level resource or a child resource, but not an extension resource.

R1A03A - `Resource` modules MAY also provision descendants of the target resource and extension resources scoped to the target resource.

R1A040 - `ResourceSpec` modules MUST specialize the target resource for a specific scenario and meet all `Resource` module requirements except the requirement for general-purpose use.

R1A04A - `ResourceSpec` modules MAY fix the value of any resource setting. They MUST NOT expose a setting they fix as a module input.

R1A050 - `ResourceChildCollection` modules MUST provision only a collection of child resources of one type under an existing parent.

R1A060 - `ResourceExtension` modules MUST provision only extension resources of one type at the target scope.

R1A070 - `Pattern` modules MUST coordinate multiple primary resources or a related collection of resources for a single consumer task by managing their relationships or shared configuration.

R1A07A - `Pattern` modules MUST do more than provision child or extension resources for one target resource, even when those resources share configuration.

## B. Module Paths

R1B010 - Module paths under `src/Azure/resources` and `src/Azure/specs` MUST preserve all type segments of the target resource type, in their original hierarchy order.

R1B01A - The `{service-label}` path segment MUST equal the resource provider namespace with the leading `Microsoft.` prefix removed if present.

R1B01B - Each resource type segment in a module path MUST exactly match the corresponding segment of the fully qualified resource type.

Path templates:

- `src/Azure/library/{name}.bicep`
- `src/Azure/library/{service-label}/{resource-type}.bicep`
- `src/Azure/resources/{service-label}/{type-path}/main.bicep`
- `src/Azure/specs/{service-label}/{type-path}/{name}.bicep`
- `src/Azure/patterns/{domain}/{name}.bicep`
- `src/Azure/patterns/{domain}/{subdomain}/{name}.bicep`

`{type-path}` is everything after the first `/` in the fully qualified target resource type, with spelling, case, and `/` separators unchanged. For `Microsoft.Storage/storageAccounts/blobServices/containers`, `{service-label}` is `Storage` and `{type-path}` is `storageAccounts/blobServices/containers`.

## C. API Versions

R1C010 - The default API version for each resource type MUST be the latest stable version for which the [specified Bicep CLI](../../readme.md#bicep-compatibility) includes a type definition.

R1C01A - A preview API version MAY be used only if the specified Bicep CLI includes its type definition and it provides a capability required by the Foundation that no supported stable version of that resource type provides.

R1C020 - Each resource declaration that uses a preview API version MUST have a justification immediately above it that names the required preview-only capability or points to the declaration that documents it.

Example justification when suppressing `use-recent-api-versions`:

```bicep
#disable-next-line use-recent-api-versions // The preview version is required for endpointProtocol, metadataSearch, and regionalEndpoints.
```

R1C030 - All references to the same fully qualified resource type MUST use the same API version throughout the Foundation.

## D. Security Baseline

R1D010 - Modules MUST use Entra ID exclusively for data-plane access wherever the resource supports it.

R1D01A - Modules MUST disable alternative data-plane access methods wherever the resource supports Entra ID.

R1D020 - Modules MUST set configurable minimum TLS versions to the highest version supported by the selected service, SKU, and API version.

R1D030 - Resource modules MUST expose `publicNetworkAccess` or separate ingestion and query network-access settings wherever the resource supports them.

R1D040 - Exposed firewall allow-rule collections MAY be nullable.

R1D050 - Modules MUST disable trusted-service exceptions unless explicitly enabled by the consumer.

R1D060 - Modules MUST use only platform-managed keys for service-managed encryption at rest.

R1D06A - Modules MUST NOT expose customer-managed key configuration for service-managed encryption at rest.

## E. Module Interface

This section applies only to resource modules.
For spec modules, the rules below govern only inputs exposed by the spec.

### 1. General Requirements

R1E110 - Resource modules MUST use the standard interface below.

R1E11A - Resource modules MAY expose domain-specific parameters only when they do not replace standard resource fields, child or extension collections, or required parent names.

### 2. Resource Settings

R1E210 - Resource modules MUST expose `settings`.

R1E21A - Resource modules MUST expose consumer-configurable `identity`, `location`, `properties`, `sku`, `tags`, and `zones` under `settings` using those field names when supported by the primary resource.

R1E220 - Resource modules MUST expose `settings.name`, except for GUID names derived by the module.

R1E22A - Resource modules MAY omit `settings.name` only for resources whose names must be GUIDs.

R1E22B - Resource modules omitting `settings.name` MUST derive the GUID with `guid()` from the parent or scope ID and the required inputs identifying the resource within it.

R1E230 - Exposed `settings.properties` MUST represent the primary resource's `properties` object using its resource-derived type or an explicitly declared subset.

### 3. Parent Resources

R1E310 - Resource modules whose primary resource is a child resource type MUST expose all required ancestor names as top-level parameters.

R1E320 - Resource modules requiring only the direct parent's name MUST name its parameter `parentName`.

R1E330 - Resource modules requiring multiple ancestor names MUST name each parameter `parent<ResourceType>Name`, such as `parentNamespaceName` and `parentTopicName`.

### 4. Child Resources

R1E410 - Resource modules MUST expose `resources` if and only if they provision child resources.

R1E41A - The `resources` parameter MUST be an inline object with one array property for each child resource type.

R1E41B - Each child collection property MUST use the corresponding child resource type segment as its name.

R1E41C - Each child collection MUST use the corresponding `<ChildResourceType>Resource` type for its items.

R1E41D - The `resources` parameter MUST use `@secure()` when any child resource value is sensitive.

### 5. Extension Resources

R1E510 - Resource modules whose primary resource type is a top-level resource type MUST expose a required `extensions` parameter.

R1E520 - Resource modules whose primary resource is a child resource type MUST expose `extensions` if and only if they provision extension resources.

R1E530 - The `extensions` object MUST group scoped non-child resources by provider or concern, such as `Authorization`, `Insights`, or `Maintenance`.

## F. Diagnostic Settings

R1F010 - Resource modules MUST expose `extensions.Insights.diagnosticSettings` for each provisioned resource supporting diagnostic settings, except workspace-based `Microsoft.Insights/components`.

R1F01B - Modules MUST provision diagnostic settings supplied in each resource's collection for that resource.

R1F01C - Diagnostic settings collections MAY be empty.

R1F020 - Each diagnostic settings collection exposed by a module MUST belong to the resource it configures.

## G. Role Assignments

R1G010 - Modules exposing `extensions.Authorization.roleAssignments` MUST allow consumers to omit role assignments by omitting `extensions.Authorization` or its `roleAssignments` collection.

R1G01A - Modules MAY require `extensions.Authorization.roleAssignments` when `extensions.Authorization` is supplied.

## H. Outputs

R1H010 - Resource modules MUST NOT declare outputs.

R1H020 - Modules MUST NOT output complete resource objects.

R1H030 - Output names MUST match the resource field names they represent.

R1H03A - Resource `properties` outputs MUST be grouped under `properties`.

## I. Types

### 1. Type Names

R1I110 - A type named `Resource` MUST represent settings that match the resource schema and require no translation or completion.

R1I120 - Complete settings that match the child resource schema MUST use the `<ChildResourceType>Resource` name.

R1I130 - Types representing only the properties defined by the resource schema MAY use `Properties` or `<Kind>Properties`.

### 2. Type Definitions

R1I210 - Consumers of `Resource` types MAY supply deployment context such as `parent` or `scope`.

## J. Bicep Implementation

### 1. File Structure

R1J110 - Extension resources MUST appear in the `EXTENSIONS` section.

### 2. Resource Declarations

R1J210 - Resource declarations MUST use symbolic names in the form `<Provider>_<resourceType>_<childResourceType>...<InstanceSuffix>`, including every child type segment, except for the shortened nested names permitted below.

R1J21A - `<Provider>` MUST be the resource provider namespace without `Microsoft.`, such as `Network` for `Microsoft.Network`.

R1J21B - Resource type segments in symbolic names MUST preserve the casing in the resource type, such as `virtualNetworks` and `subnets`.

R1J21C - `<InstanceSuffix>` MUST be `_` or `__<Name>`.

R1J21D - `<Name>` MUST deterministically identify the resource instance.

R1J21E - Nested child resource declarations, including `existing` declarations, MAY use `<childResourceType><InstanceSuffix>`, such as `containers_` or `containers__Default`.

### 3. Resource References

R1J310 - Consumers MUST access resources deployed by resource modules through `existing` declarations using the deployed names and scopes.

## K. Descriptions

### 1. Spec Descriptions

R1K110 - Spec descriptions MUST be multiline strings.

R1K11A - The first line of a spec description MUST start with `Provisions <resource or resource set> for <scenario or purpose>.`

R1K120 - Spec descriptions MUST include a `Decisions:` list for defaults, restrictions, dependencies, or consumer responsibilities not represented by their parameters.

R1K12A - `Decisions:` lists MUST follow a blank line.

R1K12B - Each decision MUST be a `- ` bullet describing spec-specific behavior, constraints, dependencies, or consumer responsibilities.

R1K12C - Decision bullets MUST NOT list parameter values or repeat applicable Foundation requirements.

### 2. Resource ID Descriptions

R1K210 - Descriptions for resource ID properties MUST use `The ID of the <provider/type> resource.` with the canonical resource type.
