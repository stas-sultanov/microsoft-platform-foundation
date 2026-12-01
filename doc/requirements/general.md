This document defines general requirements for all Foundation components.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [Supported Configurations](#supported-configurations)
- [Security Configuration](#security-configuration)
- [Module Interface](#module-interface)
	- [Outputs](#outputs)
- [Types](#types)
	- [Type Selection](#type-selection)
	- [Type Names](#type-names)
	- [Type Definitions](#type-definitions)
- [Input Validation](#input-validation)
	- [Input Constraints](#input-constraints)
	- [Validation Messages](#validation-messages)
- [Bicep Implementation](#bicep-implementation)
	- [File Structure](#file-structure)
	- [Imports](#imports)
	- [Function Calls](#function-calls)
	- [Resource Declarations](#resource-declarations)
	- [Resource References](#resource-references)
- [Metadata](#metadata)
- [Descriptions](#descriptions)
- [Verification](#verification)
	- [Build Requirements](#build-requirements)
	- [Rule Suppressions](#rule-suppressions)
- [Compatibility](#compatibility)

## Supported Configurations

R0010 - Modules MUST NOT expose or deploy properties or configurations documented by Microsoft as deprecated, retired, or unsupported, even when present in the API schema.

## Security Configuration

R0020 - Modules MUST explicitly set configurable security controls fixed by applicable platform security requirements or a documented stricter module-specific decision.

R002A - Module interfaces MUST NOT allow consumers to weaken fixed security controls.

R002B - Modules MUST require explicit consumer values, without defaults, for access-control settings not fixed by the module when omitting those values would otherwise permit access.

## Module Interface

R0030 - Modules without exactly one primary resource MAY use domain-specific parameters.

R0040 - Modules MUST set fields fixed by applicable Foundation requirements or a documented module-specific decision.

### Outputs

R0050 - Modules MUST NOT output secrets, passwords, or authentication keys, except where explicitly permitted by applicable platform requirements.

R005A - Permitted secret outputs MUST be marked `@secure()`.

## Types

### Type Selection

R0060 - Parameters and user-defined object properties MUST declare explicit types other than `any`.

R006A - Resource-setting objects MUST declare explicit value types for all accepted properties, including map entries.

R0070 - Modules MUST use a type provided by `resourceInput` only when it is a primitive type that enforces a required constraint or a non-primitive type that fully satisfies the module's requirements.

### Type Names

R0080 - Types named with the `Input` suffix MUST represent values that require translation or completion in a helper or resource declaration.

R008A - The `Input` suffix MUST follow `Resource` or `Properties`, optionally preceded by a resource or scenario name.

R008B - Types for nested configuration, domain values, references, or union variants MUST NOT end in `Input`.

### Type Definitions

R0090 - Native resource-derived types MUST NOT use `@sealed()`.

R0100 - Custom object types declaring only named properties MUST use `@sealed()` at every nesting level, including custom object types used as map values.

R010A - Array items with object types MUST use a named type when Bicep does not support inline `@sealed()`.

R0110 - Object types that use `*:` to declare maps MUST remain open.

## Input Validation

### Input Constraints

R0120 - Modules MUST use Bicep types and decorators to express input constraints.

R012A - Modules MUST use template validation for input constraints that Bicep types and decorators cannot express.

R0130 - Modules MUST reject inputs that violate applicable Foundation requirements or their documented module-specific requirements.

R0140 - Parameter default values MUST satisfy applicable Foundation requirements and the parameter's declared constraints.

R0150 - `@validate()` MUST target the parameter or property that owns the invariant.

R015A - Conditions for one invariant MUST be combined in one predicate.

R0160 - Constraints intrinsic to a user-defined type property MUST be expressed only by decorators on that property.

### Validation Messages

R0170 - Validation messages MUST use declarative English, start with an uppercase letter or a case-sensitive identifier, and end with a period.

R0180 - Validation messages MUST use the applicable template below.

R018A - Messages for unlisted constraints MUST use `<subject> must <constraint>.` or `<subject> must not <constraint>.` For conditional constraints, these templates MUST be preceded by `When <condition>, `.

R018B - Messages for combined predicates MAY use separate sentences for conditional and unconditional constraints. Each conditional sentence MUST identify its condition.

R0190 - Validation messages MUST NOT use the imperative verbs `Supply` or `Provide`, or the phrases `requires`, `is required`, `cannot`, or `does not support`.

R0200 - Validation messages MUST use declared property names or terms defined by the module interface.

R0210 - String literal values in validation messages MUST be enclosed in double quotes.

R0220 - Equivalent constraints MUST use the same template, with changes only to subjects, values, conditions, and collection scope.

| Constraint              | Template                                                          |
| ----------------------- | ----------------------------------------------------------------- |
| Exactly one specified   | `Exactly one of x or y must be specified.`                        |
| At most one specified   | `At most one of x or y may be specified.`                         |
| At least one specified  | `At least one of x or y must be specified.`                       |
| At most one enabled     | `At most one of x or y may be true.` (use `enabled` for policies) |
| Required dependency     | `When y is true, x must be specified.`                            |
| Conditional value       | `When <condition>, x must be <value>.`                            |
| Conditional prohibition | `When <condition>, x must not be specified.`                      |
| Allowed values          | `<subject> must be <value1> or <value2>.`                         |
| Uniqueness              | `<subject> must be unique <scope>.`                               |
| Format or range         | `<subject> must <format or range constraint>.`                    |

R0230 - Lists of three or more alternatives MUST use `x, y, or z`.

R0240 - Messages for combined predicates MUST describe every condition.

R024A - Validation messages MUST preserve the predicate's meaning, including exactly one versus at most one, specified versus nonempty, and specified versus true or enabled.

R024B - Validation messages MUST state additional requirements such as nonempty, pinned, or complete.

## Bicep Implementation

### File Structure

R0250 - Sections MUST appear in this order: Metadata, Scope, Bicep extensions, Imports, Types, Functions, Parameters, Variables, Existing resources, Resources, Extensions, Outputs.

R025A - Files MAY omit sections that contain no declarations.

R0260 - Metadata MUST have no section header.

R0270 - Section headers after Metadata MUST use block comments, such as `/* PARAMETERS */`.

R027A - Sections MAY be divided into subsections using `/* <SECTION> - <SUBSECTION> */` headers.

R0280 - Bicep `extension` statements MUST appear in the `BICEP EXTENSIONS` section.

R0290 - Declarations MUST be sorted alphabetically by declared name within each section or subsection.

### Imports

R0300 - Imports MUST use `import * as <Namespace> from '<path>'`.

R030A - Imported symbols MUST be accessed through their import namespace.

### Function Calls

R0310 - Built-in function calls MUST use their namespace, such as `sys.map` or `az.resourceId`.

### Resource Declarations

R0320 - Every resource a module provisions or configures MUST have a resource declaration in that module or a composed module.

### Resource References

R0330 - Each `existing` declaration that references a resource deployed by a module MUST depend on that module through `dependsOn`.

## Metadata

R0340 - Metadata MUST include the author block and module description.

R034A - The author block MUST match the following declaration:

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

R0350 - Boolean descriptions MUST start with `Specifies whether <subject> <condition>.`

R035A - Boolean descriptions MUST NOT contain `whether or not`, `flag`, or imperative instructions.

R0360 - Descriptions of properties whose availability or supported values depend on a SKU MUST state the applicable SKU constraint.

R036A - When a property can be specified only for certain SKUs, its description MUST append `\r\nAvailable only when <condition>.`, where `<condition>` identifies the applicable SKU values.

R036B - When only a specific property value depends on the SKU, its description MUST identify that value and the applicable SKU constraint without implying that other values are unavailable.

R0370 - Properties containing Entra object, subscription, tenant, or application IDs MUST NOT use the [Azure resource ID description template](azure.md#resource-id-descriptions).

## Verification

R0380 - All Bicep files MUST comply with the compiler, linter, and formatter rules configured in [bicepconfig.json](../../src/bicepconfig.json).

### Build Requirements

R038A - Modules MUST pass all checks configured in [bicepconfig.json](../../src/bicepconfig.json).

R0390 - A targeted build MUST include changed files and every Bicep file that directly or transitively imports a changed exported type, function, or variable, or references a changed module interface.

R039A - Targeted builds MUST use [Build.ps1](../../tools/Build.ps1) with `-Files` as a PowerShell string array of paths relative to `SourceRoot`, whose default value is `src`.

R0400 - Full builds MUST omit `-Files`.

### Rule Suppressions

R0410 - Rule suppressions MUST cover only the Bicep lines that trigger the rule.

R0420 - Each rule suppression MUST include a comment naming the suppressed rule and explaining why the suppression is necessary.

## Compatibility

R0430 - Consumers MUST pin the Foundation version they use.

R0440 - Consumers MUST validate affected workloads before adopting a new Foundation version.
