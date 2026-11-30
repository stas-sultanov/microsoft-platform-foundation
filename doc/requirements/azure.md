This document defines requirements specific for Azure components under `src/Azure`.
The [General Requirements](general.md) also apply.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [Module Categories](#module-categories)
- [Module Paths](#module-paths)
- [API Versions](#api-versions)
- [Security Baseline](#security-baseline)
- [Module Interface](#module-interface)
	- [General Requirements](#general-requirements)
	- [Resource Settings](#resource-settings)
	- [Parent Resources](#parent-resources)
	- [Child Resources](#child-resources)
	- [Extension Resources](#extension-resources)
- [Diagnostic Settings](#diagnostic-settings)
- [Role Assignments](#role-assignments)
- [Outputs](#outputs)
- [Types](#types)
	- [Type Names](#type-names)
	- [Type Definitions](#type-definitions)
- [Bicep Implementation](#bicep-implementation)
	- [File Structure](#file-structure)
	- [Resource Declarations](#resource-declarations)
	- [Resource References](#resource-references)
- [Descriptions](#descriptions)
	- [Spec Descriptions](#spec-descriptions)
	- [Resource ID Descriptions](#resource-id-descriptions)

## Module Categories

RA010 - Azure library modules MUST declare only types and functions, apart from metadata and imports.

RA020 - Azure resource modules MUST target one primary Azure resource type for general-purpose use.

RA02A - Azure resource modules MUST create their primary resource.

RA030 - Azure spec modules MUST specialize one primary Azure resource type for a specific scenario.

RA03A - Azure spec modules MUST create their primary resource specialization.

RA03B - Azure spec modules MUST implement scenario-specific decisions and constraints.

RA03C - Azure spec modules MAY fix any resource configuration value for their scenario, including `sku`, provided the fixed value satisfies applicable Foundation requirements.

RA040 - Azure resource and spec modules MAY create child resources and extension resources of their primary resource.

RA050 - Azure pattern modules MUST coordinate multiple primary resources or a related resource collection.

RA05A - Azure pattern modules MUST manage the relationships or shared configuration that make the composition a single consumer task.

RA05B - Modules MUST NOT be classified as patterns solely because they manage child or extension resources of one primary resource.

## Module Paths

RA060 - Module paths under `src/Azure/resources` and `src/Azure/specs` MUST preserve all type segments of the primary resource type, in their original hierarchy order.

RA06A - The `{service-label}` path segment MUST match the Azure resource provider namespace without the `Microsoft.` prefix.

RA06B - The `{resource-type}`, `{child-resource-type}`, `{level1-child-resource-type}`, and `{level2-child-resource-type}` path segments MUST match the corresponding segments of the fully qualified Azure resource type.

Path templates:

- `src/Azure/library/{name}.bicep`
- `src/Azure/library/{service-label}/{resource-type}.bicep`
- `src/Azure/resources/{service-label}/{resource-type}/main.bicep`
- `src/Azure/resources/{service-label}/{resource-type}/{child-resource-type}/main.bicep`
- `src/Azure/resources/{service-label}/{resource-type}/{level1-child-resource-type}/{level2-child-resource-type}/main.bicep`
- `src/Azure/specs/{service-label}/{resource-type}/{name}.bicep`
- `src/Azure/specs/{service-label}/{resource-type}/{child-resource-type}/{name}.bicep`
- `src/Azure/specs/{service-label}/{resource-type}/{level1-child-resource-type}/{level2-child-resource-type}/{name}.bicep`
- `src/Azure/patterns/{domain}/{name}.bicep`
- `src/Azure/patterns/{domain}/{subdomain}/{name}.bicep`

## API Versions

An Azure resource type includes its resource provider namespace and all parent and child resource type segments.
Parent and child resource types are distinct resource types.

RA070 - API versions MUST be selected from those recognized by the Bicep CLI version specified in [Bicep Compatibility](../../readme.md#bicep-compatibility).

RA080 - All API version references for the same Azure resource type MUST use one version across the entire Foundation.

RA090 - Each Azure resource type MUST use the latest stable API version recognized by that Bicep version, except for permitted preview use.

RA100 - An Azure resource type MAY use a preview API version only for a required capability of that resource type unavailable in stable API versions recognized by that Bicep version.

RA10A - An Azure resource type using a preview API version MUST use the latest preview recognized by that Bicep version that supports the required capability, unless a specific limitation prevents its use. Each resource declaration using an earlier preview version MUST explain that limitation in its justification.

RA110 - Each preview resource declaration MUST have a justification immediately above it identifying the required preview-only capability or referencing the declaration that requires it.

RA11A - A `use-recent-api-versions` suppression for preview MUST appear immediately above the affected resource declaration, with its justification in this format:

```bicep
#disable-next-line use-recent-api-versions // endpointProtocol, metadataSearch, and regionalEndpoints are available only in the preview API.
```

RA120 - API version consistency MUST pass [Sync-ApiVersions.ps1](../../tools/Sync-ApiVersions.ps1) with `-RunMode Verify -GroupBy Resource` over the entire `src` tree.

## Security Baseline

RA130 - Modules MUST use Entra ID exclusively for data-plane access wherever the resource supports it.

RA13A - Modules MUST disable alternative data-plane access methods wherever the resource supports Entra ID.

RA140 - Modules MUST set configurable minimum TLS versions to the highest version supported by the selected service, SKU, and API version.

RA150 - Azure resource modules MUST expose `publicNetworkAccess` or separate ingestion and query network-access settings wherever the resource supports them.

RA160 - Exposed firewall allow-rule collections MUST be optional inputs.

RA170 - Modules MUST disable trusted-service exceptions unless explicitly enabled by the consumer.

RA180 - Modules MUST use only Azure platform-managed keys for service-managed encryption at rest.

RA18A - Modules MUST NOT expose customer-managed key configuration for service-managed encryption at rest.

## Module Interface

This section applies only to Azure resource and spec modules.
For spec modules, the rules below govern only inputs exposed by the spec.

### General Requirements

RA190 - Azure resource and spec modules MUST use the standard interface below.

RA19A - Azure resource and spec modules MAY expose domain-specific parameters only when they do not replace standard resource fields, child or extension collections, or required parent names.

### Resource Settings

RA200 - Azure resource modules MUST expose `settings`.

RA20A - Azure resource modules MUST expose consumer-configurable `identity`, `location`, `properties`, `sku`, `tags`, and `zones` under `settings` using those Azure field names when supported by the primary resource.

RA210 - Azure resource modules MUST expose `settings.name`, except for GUID names derived by the module.

RA21A - Azure resource modules MAY omit `settings.name` only for resources whose names must be GUIDs.

RA21B - Azure resource modules omitting `settings.name` MUST derive the GUID with `guid()` from the parent or scope ID and the required inputs identifying the resource within it.

RA220 - Exposed `settings.properties` MUST represent the primary resource's Azure `properties` object using its resource-derived type or an explicitly declared subset.

### Parent Resources

RA230 - Azure resource modules whose primary resource is a child resource type MUST expose all required ancestor names as top-level parameters.

RA23A - Modules requiring only the direct parent's name MUST name its parameter `parentName`.

RA23B - Modules requiring multiple ancestor names MUST name each parameter `parent<ResourceType>Name`, such as `parentNamespaceName` and `parentTopicName`.

### Child Resources

RA240 - Azure resource modules MUST expose `resources` if and only if they provision child resources.

RA24A - The `resources` parameter MUST be an inline object with one array property for each child resource type.

RA24B - Each child collection property MUST use the corresponding child resource type segment as its name.

RA24C - Each child collection MUST use the corresponding `<ChildResourceType>Resource` type for its items.

RA24D - The `resources` parameter MUST use `@secure()` when any child resource value is sensitive.

### Extension Resources

RA250 - Azure resource modules whose primary resource type is a top-level Azure resource type MUST expose a required `extensions` parameter.

RA260 - Azure resource modules whose primary resource is a child resource type MUST expose `extensions` if and only if they provision extension resources.

RA270 - The `extensions` object MUST group scoped non-child resources by provider or concern, such as `Authorization`, `Insights`, or `Maintenance`.

## Diagnostic Settings

RA280 - Azure resource modules MUST expose `extensions.Insights.diagnosticSettings` for each provisioned resource supporting diagnostic settings, except workspace-based `Microsoft.Insights/components`.

RA28A - Each diagnostic settings collection MUST belong to the resource it configures.

RA28B - Modules MUST provision diagnostic settings supplied in each resource's collection for that resource.

RA28C - Diagnostic settings collections MAY be empty.

## Role Assignments

RA290 - Modules exposing `extensions.Authorization.roleAssignments` MUST allow consumers to omit role assignments by omitting `extensions.Authorization` or its `roleAssignments` collection.

RA29A - Modules MAY require `extensions.Authorization.roleAssignments` when `extensions.Authorization` is supplied.

## Outputs

RA300 - Azure resource and spec modules MUST NOT declare outputs.

RA310 - Modules MUST NOT output complete Azure resource objects.

RA320 - Output names MUST match the Azure resource field names they represent.

RA32A - Azure resource `properties` outputs MUST be grouped under `properties`.

## Types

### Type Names

RA330 - A type named `Resource` MUST represent Azure-shaped resource settings that require no translation or completion.

RA340 - Complete Azure-shaped child resource settings MUST use the `<ChildResourceType>Resource` name.

RA350 - Types representing only Azure-shaped properties MAY use `Properties` or `<Kind>Properties`.

### Type Definitions

RA360 - Consumers of `Resource` types MAY supply deployment context such as `parent` or `scope`.

## Bicep Implementation

### File Structure

RA370 - Azure extension resources MUST appear in the `EXTENSIONS` section.

### Resource Declarations

RA380 - Resource declarations MUST use symbolic names in the form `<Provider>_<resourceType>_<childResourceType>...<InstanceSuffix>`, including every child type segment, except for the shortened nested names permitted below.

RA38A - `<Provider>` MUST be the Azure provider namespace without `Microsoft.`, such as `Network` for `Microsoft.Network`.

RA38B - Resource type segments in symbolic names MUST preserve the casing in the Azure resource type, such as `virtualNetworks` and `subnets`.

RA38C - `<InstanceSuffix>` MUST be `_` or `__<Name>`.

RA38D - `<Name>` MUST deterministically identify the resource instance.

RA38E - Nested child resource declarations, including `existing` declarations, MAY use `<childResourceType><InstanceSuffix>`, such as `containers_` or `containers__Default`.

### Resource References

RA390 - Consumers MUST access resources deployed by Azure resource and spec modules through `existing` declarations using the deployed names and scopes.

## Descriptions

### Spec Descriptions

RA400 - Spec descriptions MUST be multiline strings.

RA40A - The first line of a spec description MUST start with `Provisions <resource or resource set> for <scenario or purpose>.`

RA410 - Spec descriptions MUST include a `Decisions:` list for defaults, restrictions, dependencies, or consumer responsibilities not represented by their parameters.

RA41A - `Decisions:` lists MUST follow a blank line.

RA41B - Each decision MUST be a `- ` bullet describing spec-specific behavior, constraints, dependencies, or consumer responsibilities.

RA41C - Decision bullets MUST NOT list parameter values or repeat applicable Foundation requirements.

### Resource ID Descriptions

RA420 - Descriptions for Azure resource ID properties MUST use `The ID of the <provider/type> resource.` with the canonical Azure resource type.
