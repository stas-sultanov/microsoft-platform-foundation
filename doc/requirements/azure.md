This document defines requirements for Azure Bicep modules in `src/Azure`.
The [General Requirements](general.md) also apply.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [Terminology](#terminology)
- [A. Module Kinds](#a-module-kinds)
- [B. Module Paths](#b-module-paths)
- [C. Security Baseline](#c-security-baseline)
- [D. API Versions](#d-api-versions)
- [E. Module Parameters - Resource](#e-module-parameters---resource)
	- [1. settings](#1-settings)
	- [2. parent](#2-parent)
	- [3. resources](#3-resources)
	- [4. extensions](#4-extensions)
- [F. Module Parameters - Resource Child Collection](#f-module-parameters---resource-child-collection)
	- [1. parent](#1-parent)
	- [2. resources](#2-resources)
- [G. Module Outputs](#g-module-outputs)
- [H. Types](#h-types)
	- [1. Type Names](#1-type-names)
	- [2. Type Usage](#2-type-usage)
- [I. Descriptions](#i-descriptions)
	- [1. Resource Module Descriptions](#1-resource-module-descriptions)
	- [2. Resource ID Descriptions](#2-resource-id-descriptions)
- [J. Bicep Implementation](#j-bicep-implementation)
	- [1. Libraries and Exports](#1-libraries-and-exports)
	- [2. File Structure](#2-file-structure)
	- [3. Resource Declarations](#3-resource-declarations)
	- [4. Resource References](#4-resource-references)

## Terminology

- **Target resource type**: the resource type a module targets; equivalent to its primary resource type.
- **Resource module**: a module of kind `Resource` or `ResourceSpec`.
- **Spec module**: a module of kind `ResourceSpec`.

## A. Module Kinds

R1A010 - Each Bicep module in Foundation Azure MUST have exactly one kind. The allowed kinds are `Library`, `Resource`, `ResourceSpec`, `ResourceChildCollection`, `ResourceExtension`, and `Pattern`.

R1A01A - Each module MUST declare its kind in `metadata kind`.

R1A020 - `Library` modules MUST serve only to define reusable types, functions, and variables.

R1A030 - `Resource` modules MUST provision exactly one general-purpose target resource, either a top-level resource or a child resource, but not an extension resource.

R1A03A - Resource modules MUST limit additional resources they provision to descendants of the target resource and extension resources scoped to the target resource or its descendants. The only exception is diagnostic settings on a private endpoint's Azure-managed network interface (R1E41B).

R1A040 - `ResourceSpec` modules MUST specialize the target resource for a specific scenario and meet all `Resource` module requirements except the requirement for general-purpose use.

R1A04A - `ResourceSpec` modules MAY fix resource settings other than the target resource name. They MUST NOT expose a setting they fix as a module input.

R1A050 - `ResourceChildCollection` modules MUST provision only a collection of child resources of one type under an existing parent.

R1A060 - `ResourceExtension` modules MUST provision only extension resources of one type at the target scope.

R1A070 - `Pattern` modules MUST coordinate multiple primary resources or a related collection of resources for a single consumer task by managing their relationships or shared configuration.

R1A07A - `Pattern` modules MUST do more than provision child or extension resources for one target resource, even when those resources share configuration.

## B. Module Paths

R1B010 - Resource-type-specific module paths under `src/Azure/resources` MUST preserve all type segments of the target resource type, in their original hierarchy order.

R1B01A - The `{service-label}` path segment MUST equal the resource provider namespace with the leading `Microsoft.` prefix removed if present.

R1B01B - Each resource type segment in a module path MUST exactly match the corresponding segment of the fully qualified resource type.

Path templates:

- `src/Azure/resources/library.bicep`
- `src/Azure/resources/{service-label}/{type-path}/library.bicep`
- `src/Azure/resources/{service-label}/{type-path}/main.bicep`
- `src/Azure/resources/{service-label}/{type-path}/{name}.bicep`
- `src/Azure/patterns/{domain}/{name}.bicep`
- `src/Azure/patterns/{domain}/{subdomain}/{name}.bicep`

`{type-path}` is everything after the first `/` in the fully qualified target resource type, with spelling, case, and `/` separators unchanged. For `Microsoft.Storage/storageAccounts/blobServices/containers`, `{service-label}` is `Storage` and `{type-path}` is `storageAccounts/blobServices/containers`.

## C. Security Baseline

R1C010 - Modules MUST use Entra ID exclusively for data-plane access wherever the resource supports it.

R1C01A - Modules MUST disable alternative data-plane access methods wherever the resource supports Entra ID.

R1C020 - Modules MUST set configurable minimum TLS versions to the highest version supported by the selected service.

R1C030 - Modules MUST use only platform-managed keys for service-managed encryption at rest.

R1C03A - Modules MUST NOT expose settings for service-managed encryption at rest, including key selection, encryption policies, and which data or services are encrypted.

R1C040 - If omitting an optional service property grants access or permits a security restriction to be bypassed, the module MUST expose that property as a required input unless it fixes the property's value.

R1C04A - Modules MUST use the consumer's explicit value for these properties without supplying a default or fallback.

## D. API Versions

R1D010 - The default API version for each resource type MUST be the latest stable version for which the [specified Bicep CLI](../../readme.md#bicep-compatibility) includes a type definition.

R1D01A - A preview API version MAY be used only if the specified Bicep CLI includes its type definition and it provides a capability required by the Foundation that no supported stable version of that resource type provides.

R1D020 - Each resource declaration that uses a preview API version MUST have a justification immediately above it that names the required preview-only capability or points to the declaration that documents it.

Example justification when suppressing `use-recent-api-versions`:

```bicep
#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
```

R1D030 - All references to the same fully qualified resource type MUST use the same API version throughout the Foundation.

## E. Module Parameters - Resource

This section applies only to resource modules.

### 1. settings

R1E110 - Resource modules MUST expose a required `settings` object parameter for the target resource.

R1E11A - Resource modules MUST limit the top-level fields of the `settings` type to `identity`, `location`, `name`, `properties`, `sku`, `tags`, and `zones`. They MUST declare each listed field if and only if the target resource type supports it and the consumer can configure all or part of its value through the module.

R1E11B - Resource modules of kind `ResourceSpec` MUST omit fully fixed fields such as `sku`, `zones`, or `properties` from the `settings` type. If they fix only part of `properties`, they MUST NOT expose the fixed values through `settings.properties`.

R1E120 - Resource modules MUST require `settings.name` and use it unchanged as the target resource name. The only exception is when the module generates a GUID required by the target resource type.

R1E12A - Resource modules whose target resource type does not require a GUID name MUST use `string` for `settings.name` unless Azure requires a single fixed name, in which case they MAY use that string literal. For `string`, modules MUST set `@minLength()` to the documented minimum or 1 if unspecified, and MUST set `@maxLength()` only when a maximum is documented, using that maximum. See the [documented name length limits](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/resource-name-rules) for the target type.

R1E12B - Resource modules that generate the target resource name MUST omit `settings.name` and use `guid()` with the parent or scope ID and the inputs that identify the target resource within it.

R1E130 - Resource modules that expose `settings.properties` MUST map its values to the target resource's `properties`.

R1E13A - Resource modules MAY expose `settings.properties` in a structure that differs from the target resource's `properties` schema.

R1E140 - Resource modules that expose `settings.tags` MUST use the `Tags` type exported by the [shared resource library](../../src/Azure/resources/library.bicep) for that field.

R1E150 - Resource modules that expose `settings.identity` for a purpose other than encryption with customer-managed keys MUST allow only managed identity modes supported by the target resource type.

R1E15A - Resource modules MUST use types from the [shared resource library](../../src/Azure/resources/library.bicep) for the exposed `settings.identity` field: `Identity` unchanged, a single exported `Identity` variant, or a union of two or more exported variants with `@discriminator('type')`.

### 2. parent

R1E210 - Resource modules whose target is a child resource MUST expose all required ancestor names as top-level parameters.

R1E220 - Resource modules requiring only the direct parent's name MUST name its parameter `parentName`.

R1E230 - Resource modules requiring multiple ancestor names MUST name each parameter `parent<ResourceType>Name`, such as `parentNamespaceName` and `parentTopicName`.

### 3. resources

R1E310 - Resource modules MUST expose `resources` when the consumer can choose which child resources to provision or configure a child resource through the module. Otherwise, they MUST omit `resources`.

R1E31A - Resource modules that expose `resources` MUST declare it as an object with one array property per child resource type that the consumer can select or configure.

R1E31B - Resource modules MUST use the corresponding child resource type segment as the name of each child collection property in `resources`.

### 4. extensions

R1E410 - Resource modules MUST expose each extension collection specified below if and only if Azure supports the corresponding extension at the resource's scope, except as specified in R1E41B. This applies separately to the target resource and each descendant the module provisions.

R1E41A - Resource modules MUST declare `extensions.Authorization.roleAssignments` as an array of [`ResourceInput`](../../src/Azure/resources/Authorization/roleAssignments/library.bicep). They MUST make `extensions.Authorization` optional and require `roleAssignments` when `Authorization` is supplied.

R1E41B - Resource modules MUST declare `extensions.Insights.diagnosticSettings` as an array of [`Resource`](../../src/Azure/resources/Insights/diagnosticSettings/library.bicep). They MUST omit this collection for workspace-based `Microsoft.Insights/components`. For `Microsoft.Network/privateEndpoints`, they MUST expose this collection for the Azure-managed network interface instead of the endpoint itself.

R1E41C - Resource modules MUST declare `extensions.Insights.dataCollectionRuleAssociations` as an array of [`Resource`](../../src/Azure/resources/Insights/dataCollectionRuleAssociations/library.bicep).

R1E41D - Resource modules MUST declare `extensions.Maintenance.configurationAssignments` as an array of [`StaticResource`](../../src/Azure/resources/Maintenance/configurationAssignments/library.bicep).

R1E420 - Resource modules MUST require `extensions` for resources with extension collections and omit it for all others. It is a parameter for the target resource and a property of the corresponding `resources` item for each descendant.

## F. Module Parameters - Resource Child Collection

### 1. parent

R1F110 - `ResourceChildCollection` modules MUST expose `parentName` as a top-level parameter when the parent's name alone identifies it within the deployment scope.

### 2. resources

R1F210 - `ResourceChildCollection` modules MUST expose a required `resources` object with a single array property named after the child resource type segment.

## G. Module Outputs

R1G010 - Modules MUST NOT declare outputs.

## H. Types

### 1. Type Names

R1H110 - A type name MUST end in `Resource` if and only if the type represents complete resource settings that match the resource schema and require no translation or completion.

R1H11A - Resource settings types MUST be named `Resource`, `ResourceInput`, `<Kind>Resource`, or `<Kind>ResourceInput` for the module's own resource type and `<Type>Resource` or `<Type>ResourceInput` for its descendants.

R1H120 - Types representing only the properties defined by the resource schema MAY use `Properties` or `<Kind>Properties`.

### 2. Type Usage

R1H210 - Consumers of types ending in `Resource` MAY supply deployment context such as `parent`, `scope`, or `location` inherited from the parent or scoped resource.

R1H220 - Types ending in `ResourceInput` MUST preserve the structure of the corresponding type ending in `Resource`. They MAY omit fields supplied during provisioning.

R1H230 - Modules MAY declare resource settings types only for the resource type identified by their directory and its descendants.

## I. Descriptions

### 1. Resource Module Descriptions

R1I110 - Resource modules MUST declare `metadata description` as a multiline string.

R1I11A - For `Resource` modules, the first line MUST be `Provisions a <fully qualified target resource type> resource.`

R1I11B - For `ResourceSpec` modules, the first line MUST be `Provisions a <fully qualified target resource type> resource for <scenario or purpose>.`

R1I120 - Resource module descriptions MUST include a `Decisions:` list of design choices for the module.

R1I12A - A blank line MUST separate the first line from the `Decisions:` heading.

R1I12B - Each decision MUST start with `- ` followed by an imperative verb and state one independent design choice in a single concise sentence.

R1I12C - Decisions MUST specify the intended configuration or behavior, not the implementation steps or rationale.

R1I130 - The description, together with applicable Foundation requirements and Microsoft documentation, MUST be sufficient to reproduce the module's public interface, supported configurations, and deployment behavior without further design choices.

R1I13A - Decisions MUST NOT restate choices already determined by applicable Foundation requirements, Microsoft documentation, or other decisions in the same module.

R1I13B - Decisions MUST NOT enumerate parameters or their allowed values.

R1I140 - Resource module descriptions MUST NOT include consumer responsibilities or instructions for using the module.

Example decisions:

```text
Decisions:
- Use "Pass-through" authentication for the data-plane proxy.
- Allow telemetry integration with Application Insights.
```

### 2. Resource ID Descriptions

R1I210 - For a single known resource type, ID descriptions MUST use `The ID of the <provider/type> resource.` or `The IDs of the <provider/type> resources.` with the canonical resource type. Otherwise, descriptions MUST identify the resource or resources by role, or use `The resource ID.` or `The resource IDs.` for generic references.

## J. Bicep Implementation

### 1. Libraries and Exports

R1J110 - Only `Library` modules MAY export types, functions, or variables.

R1J120 - Resource-type-specific libraries MUST define only scenario-independent types, functions, and variables specific to their resource type.

R1J130 - Each type, function, or variable declared in a `Library` module SHOULD be used by at least two other modules, directly or indirectly. Usage by consumers outside the Foundation counts toward this total.

### 2. File Structure

R1J210 - Extension resources MUST appear in the `EXTENSIONS` section.

### 3. Resource Declarations

R1J310 - Modules MUST set fields fixed by applicable Foundation requirements or a documented module-specific decision.

R1J320 - Resource declarations MUST use symbolic names in the form `<Provider>_<resourceType>_<childResourceType>...<InstanceSuffix>`, including every child type segment, except for the shortened nested names permitted below.

R1J32A - `<Provider>` MUST be the resource provider namespace without `Microsoft.`, such as `Network` for `Microsoft.Network`.

R1J32B - Resource type segments in symbolic names MUST preserve the casing in the resource type, such as `virtualNetworks` and `subnets`.

R1J32C - `<InstanceSuffix>` MUST be `_` or `__<Name>`.

R1J32D - `<Name>` MUST deterministically identify the resource instance.

R1J32E - Nested child resource declarations, including `existing` declarations, MAY use `<childResourceType><InstanceSuffix>`, such as `containers_` or `containers__Default`.

R1J330 - Resource modules MUST provision exactly one extension resource per item in each `extensions` collection at the corresponding resource's scope and no others. For private endpoint diagnostic settings, the scope MUST be the Azure-managed network interface (R1E41B).

### 4. Resource References

R1J410 - Consumers MUST access resources deployed by resource modules through `existing` declarations using the deployed names and scopes.
