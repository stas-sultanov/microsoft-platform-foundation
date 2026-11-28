# Foundation Requirements

This document defines the requirements that all Foundation components MUST satisfy. These requirements implement the [Foundation Decisions](decisions.md).

## Contents

- [Conformance](#conformance)
- [Module Categories](#module-categories)
- [Module Paths](#module-paths)
- [API Versions](#api-versions)
- [Supported Configurations](#supported-configurations)
- [Security Baseline](#security-baseline)
- [Module Interface](#module-interface)
- [Types](#types)
- [Input Validation](#input-validation)
- [Bicep Implementation](#bicep-implementation)
- [Metadata](#metadata)
- [Descriptions](#descriptions)
- [Verification](#verification)
- [Compatibility](#compatibility)

## Conformance

### Requirements Language

The key words MUST, MUST NOT, REQUIRED, SHOULD, SHOULD NOT, MAY, and OPTIONAL have the meanings defined in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) only when written in uppercase.

### Terminology

Azure and Microsoft Entra terminology follows Microsoft documentation. Foundation-specific terms are defined in this document.

- **Top-level resource type**: a resource type with no parent resource type.
- **Child resource type**: a resource type nested under another resource type.
- **Parent resource**: the immediate resource that owns a child resource.
- **Primary resource type**: the resource type targeted by a module; either top-level or child.
- **API-version family**: a top-level Azure resource type and all of its descendant resource types under the same resource provider namespace.
- **Security setting**: a setting governing authentication, authorization, network access, transport protection, encryption at rest, cross-tenant access, or data protection such as retention and deletion protection.

### Applicable Requirements

- All Bicep files MUST satisfy every requirement in this document applicable to their category and contents.
- Requirements for provisioned or configured resources MUST also be satisfied when those resources are managed through composed modules.
- All Bicep files MUST comply with the compiler, linter, and formatter rules configured in [bicepconfig.json](../src/bicepconfig.json).

### Module-Specific Requirements

- Modules MAY define additional module-specific requirements.
- Module-specific requirements MUST NOT weaken or contradict applicable requirements in this document.
- Modules MUST implement their documented module-specific requirements.

## Module Categories

### Azure

- Modules under `src/Azure/library` MUST declare only types and functions, apart from metadata and imports.
- Modules under `src/Azure/resources` MUST target one primary Azure resource type for general-purpose use.
- Modules under `src/Azure/resources` MUST create their primary resource.
- Modules under `src/Azure/specs` MUST specialize one primary Azure resource type for a specific scenario.
- Modules under `src/Azure/specs` MUST create their primary resource specialization.
- Modules under `src/Azure/specs` MUST implement scenario-specific decisions and constraints.
- Modules under `src/Azure/resources` and `src/Azure/specs` MAY create child resources and extension resources of their primary resource.
- Modules under `src/Azure/patterns` MUST coordinate multiple primary resources or a related resource collection.
- Modules under `src/Azure/patterns` MUST manage the relationships or shared configuration that make the composition a single consumer task.
- Modules MUST NOT be classified as patterns solely because they manage child or extension resources of one primary resource.

### Entra

- Microsoft Graph-driven Entra application artifacts MUST use modules under `src/Entra/applications`.

## Module Paths

### Azure

- Module paths under `src/Azure/resources` and `src/Azure/specs` MUST preserve all type segments of the primary resource type, in their original hierarchy order.
- The `{service-label}` path segment MUST match the Azure resource provider namespace without the `Microsoft.` prefix.
- The `{resource-type}`, `{child-resource-type}`, `{level1-child-resource-type}`, and `{level2-child-resource-type}` path segments MUST match the corresponding segments of the fully qualified Azure resource type.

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

### Entra

Path templates:

- `src/Entra/applications/{name}.bicep`

## API Versions

These requirements apply to dated Azure resource API versions.

- API versions MUST be selected from those recognized by the Bicep CLI version specified in [Bicep Compatibility](../readme.md#bicep-compatibility).
- All API-version references within an API-version family MUST use one version across the entire Foundation.
- Each API-version family MUST use the latest stable API version recognized by that Bicep version, except for permitted preview use.
- An API-version family MAY use a preview API only for a required capability unavailable in stable APIs recognized by that Bicep version.
- A family using preview MUST use the latest preview recognized by that Bicep version that supports the required capability.
- Each preview resource declaration MUST have a justification immediately above it identifying the required preview-only capability or referencing the declaration that requires it.
- A `use-recent-api-versions` suppression for preview MUST appear immediately above the affected resource declaration, with its justification in this format:

  ```bicep
  #disable-next-line use-recent-api-versions // endpointProtocol, metadataSearch, and regionalEndpoints are available only in the preview API.
  ```

- API-version consistency MUST pass [Sync-ApiVersions.ps1](../tools/Sync-ApiVersions.ps1) with `-RunMode Verify` over the entire `src` tree.

## Supported Configurations

- Modules MUST NOT expose or deploy properties or configurations documented by Microsoft as deprecated, retired, or unsupported, even when present in the API schema.

## Security Baseline

- Modules MUST use Entra ID exclusively for data-plane access wherever the resource supports it.
- Modules MUST disable alternative data-plane access methods wherever the resource supports Entra ID.
- Modules MUST set configurable minimum TLS versions to the highest version supported by the selected service, SKU, and API version.
- Modules MUST explicitly set configurable security controls fixed by this baseline or a documented stricter module-specific decision.
- Module interfaces MUST NOT allow consumers to weaken fixed security controls.
- Modules MUST require explicit consumer values, without module or platform defaults, for applicable security settings not fixed by this baseline or a documented stricter module-specific decision, except access-granting collections and trusted-service exceptions.
- Modules MUST validate that condition-dependent security inputs are supplied when applicable.
- Modules MUST expose `publicNetworkAccess` or separate ingestion and query network-access settings as required inputs wherever the resource supports them.
- Firewall allow-rule collections MUST be optional inputs.
- Modules MUST create access grants and firewall allow rules only from explicitly supplied collection entries.
- Modules MUST disable trusted-service exceptions unless explicitly enabled by the consumer.
- Modules MUST use only Azure platform-managed keys for service-managed encryption at rest.
- Modules MUST NOT expose customer-managed key configuration for service-managed encryption at rest.

## Module Interface

### General Requirements

- Modules with exactly one primary resource MUST use the standard interface below.
- Modules without exactly one primary resource MAY use domain-specific parameters.
- Single-primary-resource modules under `src/Azure/resources` and `src/Azure/specs` MAY expose domain-specific parameters only when they do not replace standard resource fields, child or extension collections, or required parent names.

### Resource Settings

- Single-primary-resource modules MUST expose `settings`.
- When supported by the primary resource, `settings` MUST expose consumer-configurable `identity`, `location`, `properties`, `sku`, `tags`, and `zones` under those Azure field names.
- Modules MUST set fields fixed by requirements in this document or a documented module-specific decision.
- Single-primary-resource modules MUST expose `settings.name`, except for GUID names derived by the module.
- Modules MAY omit `settings.name` only for resources whose names must be GUIDs.
- Modules omitting `settings.name` MUST derive the GUID with `guid()` from the parent or scope ID and the required inputs identifying the resource within it.
- When the primary resource has an Azure `properties` object, `settings.properties` MUST represent it using its resource-derived type or an explicitly declared subset.

### Parent Resources

- Modules whose primary resource is a child resource type MUST expose all required ancestor names as top-level parameters.
- Modules requiring only the direct parent's name MUST name its parameter `parentName`.
- Modules requiring multiple ancestor names MUST name each parameter `parent<ResourceType>Name`, such as `parentNamespaceName` and `parentTopicName`.

### Child Resources

- Single-primary-resource modules MUST expose `resources` if and only if they provision child resources.
- The `resources` parameter MUST be an inline object with one array property for each child resource type.
- Each child collection property MUST use the corresponding child resource type segment as its name.
- Each child collection MUST use the corresponding `<ChildResourceType>Resource` type for its items.
- The `resources` parameter MUST use `@secure()` when any child resource value is sensitive.

### Extension Resources

- Modules in `resources` and `specs` whose primary resource type is a top-level Azure resource type MUST expose a required `extensions` parameter.
- Modules whose primary resource is a child resource type MUST expose `extensions` if and only if they provision extension resources.
- The `extensions` object MUST group scoped non-child resources by provider or concern, such as `Authorization`, `Insights`, or `Maintenance`.
- Modules MUST expose `extensions.Insights.diagnosticSettings` for each provisioned resource supporting diagnostic settings, except workspace-based `Microsoft.Insights/components`.
- Each diagnostic settings collection MUST belong to the resource it configures.
- Modules MUST provision diagnostic settings supplied in each resource's collection for that resource.
- Diagnostic settings collections MAY be empty.
- Modules exposing `extensions.Authorization.roleAssignments` MUST allow consumers to omit role assignments by omitting `extensions.Authorization` or its `roleAssignments` collection.
- Modules MAY require `extensions.Authorization.roleAssignments` when `extensions.Authorization` is supplied.

### Outputs

- Modules under `src/Azure/resources` and `src/Azure/specs` MUST NOT declare outputs.
- Modules MUST NOT output complete Azure resource objects.
- Output names MUST match the Azure resource field names they represent.
- Azure resource `properties` outputs MUST be grouped under `properties`.
- Modules MUST NOT output secrets, passwords, or authentication keys, except Entra application password credentials returned by Microsoft Graph during creation.
- Permitted secret outputs MUST be marked `@secure()`.

## Types

### Type Selection

- Parameters and user-defined object properties MUST declare explicit types other than `any`.
- Resource-setting objects MUST declare explicit value types for all accepted properties, including map entries.
- Modules MUST use the native `resourceInput` type for non-primitive or schema-constrained values when its unmodified definition satisfies the module's required shape, allowed values, and constraints.
- Modules MUST use an explicit primitive or custom type, with applicable Bicep decorators, when no native `resourceInput` type exists or its unmodified definition does not meet the module's requirements.
- Modules MUST NOT use unmodified `resourceInput` types that permit omission of security inputs required by [Security Baseline](#security-baseline).

### Type Names

- A type named `Resource` MUST represent Azure-shaped resource settings that require no translation or completion.
- Complete Azure-shaped child resource settings MUST use the `<ChildResourceType>Resource` name.
- Types named with the `Input` suffix MUST represent values that require translation or completion in a helper or resource declaration.
- The `Input` suffix MUST follow `Resource` or `Properties`, optionally preceded by a resource or scenario name.
- Types representing only Azure-shaped properties MAY use `Properties` or `<Kind>Properties`.
- Types for nested configuration, domain values, references, or union variants MUST NOT end in `Input`.

### Type Definitions

- Consumers of `Resource` types MAY supply deployment context such as `parent` or `scope`.
- Native resource-derived types MUST NOT use `@sealed()`.
- Custom object types declaring only named properties MUST use `@sealed()` at every nesting level, including custom object types used as map values.
- Array items with object types MUST use a named type when Bicep does not support inline `@sealed()`.
- Object types that use `*:` to declare maps MUST remain open.

## Input Validation

### Input Constraints

- Modules MUST use Bicep types and decorators to express input constraints.
- Modules MUST use template validation for input constraints that Bicep types and decorators cannot express.
- Modules MUST reject inputs that violate requirements in this document or their documented module-specific requirements.
- Parameter default values MUST satisfy requirements in this document and the parameter's declared constraints.
- `@validate()` MUST target the parameter or property that owns the invariant.
- Conditions for one invariant MUST be combined in one predicate.
- Constraints intrinsic to a user-defined type property MUST be expressed only by decorators on that property.

### Validation Messages

- Validation messages MUST use declarative English, start with an uppercase letter or a case-sensitive identifier, and end with a period.
- Validation messages MUST use the applicable template below.
- Messages for unlisted constraints MUST use `<subject> must <constraint>.` or `<subject> must not <constraint>.`
- Validation messages MUST NOT use the imperative verbs `Supply` or `Provide`, or the phrases `requires`, `is required`, `cannot`, or `does not support`.
- Validation messages MUST use declared property names or terms defined by the module interface.
- String literal values in validation messages MUST be enclosed in double quotes.
- Equivalent constraints MUST use the same template, with changes only to subjects, values, conditions, and collection scope.

  | Constraint              | Template                                                          |
  | ----------------------- | ----------------------------------------------------------------- |
  | Exactly one specified   | `Exactly one of x or y must be specified.`                        |
  | At most one specified   | `At most one of x or y may be specified.`                         |
  | At least one specified  | `At least one of x or y must be specified.`                       |
  | At most one enabled     | `At most one of x or y may be true.` (use `enabled` for policies) |
  | Required dependency     | `x must be specified when y is true.`                             |
  | Conditional value       | `x must be <value> when <condition>.`                             |
  | Conditional prohibition | `x must not be specified when <condition>.`                       |
  | Allowed values          | `<subject> must be <value1> or <value2>.`                         |
  | Uniqueness              | `<subject> must be unique <scope>.`                               |
  | Format or range         | `<subject> must <format or range constraint>.`                    |

- Lists of three or more alternatives MUST use `x, y, or z`.
- Messages for combined predicates MUST describe every condition.
- Validation messages MUST preserve the predicate's meaning, including exactly one versus at most one, specified versus nonempty, and specified versus true or enabled.
- Validation messages MUST state additional requirements such as nonempty, pinned, or complete.

## Bicep Implementation

### File Structure

- Sections MUST appear in this order: Metadata, Scope, Bicep extensions, Imports, Types, Functions, Parameters, Variables, Existing resources, Resources, Extensions, Outputs.
- Files MAY omit sections that contain no declarations.
- Metadata MUST have no section header.
- Section headers after Metadata MUST use block comments, such as `/* PARAMETERS */`.
- Bicep `extension` statements MUST appear in the `BICEP EXTENSIONS` section.
- Azure extension resources MUST appear in the `EXTENSIONS` section.
- Declarations MUST be sorted alphabetically by declared name within each section.

### Imports

- Imports MUST use `import * as <Namespace> from '<path>'`.
- Imported symbols MUST be accessed through their import namespace.

### Function Calls

- Built-in function calls MUST use their namespace, such as `sys.map` or `az.resourceId`.

### Resource Declarations

- Every resource a module provisions or configures MUST have a resource declaration in that module or a composed module.
- Resource declarations MUST use symbolic names in the form `<Provider>_<resourceType>_<childResourceType>...<InstanceSuffix>`, including every child type segment, except for the shortened nested names permitted below.
- `<Provider>` MUST be the Azure provider namespace without `Microsoft.`, such as `Network` for `Microsoft.Network`.
- Resource type segments in symbolic names MUST preserve the casing in the Azure resource type, such as `virtualNetworks` and `subnets`.
- `<InstanceSuffix>` MUST be `_` or `__<Name>`.
- `<Name>` MUST deterministically identify the resource instance.
- Nested child resource declarations, including `existing` declarations, MAY use `<childResourceType><InstanceSuffix>`, such as `containers_` or `containers__Default`.

### Resource References

- Consumers MUST access resources deployed by modules under `src/Azure/resources` and `src/Azure/specs` through `existing` declarations using the deployed names and scopes.
- Each `existing` declaration that references a resource deployed by a module MUST depend on that module through `dependsOn`.

## Metadata

- Metadata MUST include the author block and module description.
- The author block MUST match the following declaration:

```bicep
metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
```

## Descriptions

### Spec Descriptions

- Spec descriptions MUST be multiline strings.
- The first line of a spec description MUST start with `Provisions <resource or resource set> for <scenario or purpose>.`
- Spec descriptions MUST include a `Decisions:` list for defaults, restrictions, dependencies, or consumer responsibilities not represented by their parameters.
- `Decisions:` lists MUST follow a blank line.
- Each decision MUST be a `- ` bullet describing spec-specific behavior, constraints, dependencies, or consumer responsibilities.
- Decision bullets MUST NOT list parameter values or repeat requirements in this document.

### Value Descriptions

- Boolean descriptions MUST start with `Specifies whether <subject> <condition>.`
- Boolean descriptions MUST NOT contain `whether or not`, `flag`, or imperative instructions.
- Descriptions for Azure resource ID properties MUST use `The ID of the <provider/type> resource.` with the canonical Azure resource type.
- Properties containing Entra object, subscription, tenant, or application IDs MUST NOT use the Azure resource ID description template.

## Verification

### Build Requirements

- Modules MUST pass all checks configured in [bicepconfig.json](../src/bicepconfig.json).
- A targeted build MUST include changed files and every Bicep file that directly or transitively imports a changed exported type, function, or variable, or references a changed module interface.
- Targeted builds MUST use [Build.ps1](../tools/Build.ps1) with `-Files` as a PowerShell string array of paths relative to `SourceRoot`, whose default value is `src`.
- Full builds MUST omit `-Files`.

### Rule Suppressions

- Rule suppressions MUST cover only the Bicep lines that trigger the rule.
- Each suppression comment MUST name the suppressed rule and state why the suppression is necessary.
- Linter suppressions MUST NOT authorize capabilities prohibited by requirements in this document.
- A `use-recent-api-versions` suppression for a preview API version MUST satisfy the justification requirements in [API Versions](#api-versions).

## Compatibility

- Consumers MUST treat every new Foundation version as potentially breaking.
- Consumers MUST pin the Foundation version they use.
- Consumers MUST validate affected workloads before adopting a new Foundation version.
- Foundation updates MAY introduce breaking changes when removing deprecated or unsupported configurations or strengthening security controls.
