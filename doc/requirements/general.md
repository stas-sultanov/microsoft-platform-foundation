This document defines general requirements for all Foundation components.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [A. Supported Configurations](#a-supported-configurations)
- [B. Security Configuration](#b-security-configuration)
- [C. Module Interface](#c-module-interface)
	- [1. Outputs](#1-outputs)
- [D. Types](#d-types)
	- [1. Type Selection](#1-type-selection)
	- [2. Type Names](#2-type-names)
	- [3. Type Definitions](#3-type-definitions)
- [E. Input Validation](#e-input-validation)
	- [1. Input Constraints](#1-input-constraints)
	- [2. Validation Messages](#2-validation-messages)
- [F. Bicep Implementation](#f-bicep-implementation)
	- [1. Object Union Types](#1-object-union-types)
	- [2. File Structure](#2-file-structure)
	- [3. Imports](#3-imports)
	- [4. Function Calls](#4-function-calls)
	- [5. Resource Declarations](#5-resource-declarations)
	- [6. Resource References](#6-resource-references)
- [G. Metadata](#g-metadata)
- [H. Descriptions](#h-descriptions)
- [I. Verification](#i-verification)
	- [1. Build Requirements](#1-build-requirements)
	- [2. Rule Suppressions](#2-rule-suppressions)
- [J. Compatibility](#j-compatibility)

## A. Supported Configurations

R0A010 - Modules MUST NOT expose or deploy properties or configurations documented by Microsoft as deprecated, retired, or unsupported, even when present in the API schema.

## B. Security Configuration

Whether omission permits access is evaluated for each access control using both module and platform defaults, independently of other access controls.

R0B010 - Modules MUST explicitly set security settings whose values are fixed by applicable Foundation requirements or a documented stricter module-specific decision.

R0B020 - Modules MUST expose supported, configurable security settings that they do not fix.

R0B030 - Exposed security settings MUST be required and non-nullable and MUST NOT have default values.

## C. Module Interface

R0C010 - Modules without exactly one primary resource MAY use domain-specific parameters.

R0C020 - Modules MUST set fields fixed by applicable Foundation requirements or a documented module-specific decision.

### 1. Outputs

R0C110 - Modules MUST NOT output secrets, passwords, or authentication keys, except where explicitly permitted by applicable platform requirements.

R0C11A - Permitted secret outputs MUST be marked `@secure()`.

## D. Types

### 1. Type Selection

R0D110 - Parameters and user-defined object properties MUST declare explicit types other than `any`.

R0D11A - Resource-setting objects MUST declare explicit value types for all accepted properties, including map entries.

R0D120 - Modules MUST use a type provided by `resourceInput` only when it is a primitive type that enforces a required constraint or a non-primitive type that fully satisfies the module's requirements.

### 2. Type Names

R0D210 - Types named with the `Input` suffix MUST represent values that require translation or completion in a helper or resource declaration.

R0D21A - The `Input` suffix MUST follow `Resource` or `Properties`, optionally preceded by a resource or scenario name.

R0D21B - Types for nested configuration, domain values, references, or union variants MUST NOT end in `Input`.

### 3. Type Definitions

R0D310 - Custom object types declaring only named properties MUST use `@sealed()` at every nesting level, including custom object types used as map values.

R0D320 - Object types that use `*:` to declare maps MUST remain open.

R0D330 - Custom object types used as array items MUST be declared separately as named types.

## E. Input Validation

### 1. Input Constraints

R0E110 - Modules MUST use Bicep types and decorators to express input constraints wherever possible.

R0E11A - Modules MUST use template validation for input constraints that Bicep types and decorators cannot express.

R0E120 - Modules MUST reject inputs that violate applicable Foundation requirements or their documented module-specific requirements.

R0E130 - Parameter default values MUST satisfy applicable Foundation requirements and the parameter's declared constraints.

R0E140 - `@validate()` MUST target the parameter or property that owns the invariant.

R0E14A - Conditions for one invariant MUST be combined in one predicate.

R0E150 - Constraints intrinsic to a user-defined type property MUST be expressed only by decorators on that property.

### 2. Validation Messages

R0E210 - Validation messages MUST use declarative English, start with an uppercase letter or a case-sensitive identifier, and end with a period.

R0E220 - Validation messages MUST use the applicable template below.

R0E22A - Messages for unlisted constraints MUST use `<subject> must <constraint>.` or `<subject> must not <constraint>.` For conditional constraints, these templates MUST be preceded by `When <condition>, `.

R0E22B - Messages for combined predicates MAY use separate sentences for conditional and unconditional constraints. Each conditional sentence MUST identify its condition.

R0E230 - Validation messages MUST NOT use the imperative verbs `Supply` or `Provide`, or the phrases `requires`, `is required`, `cannot`, or `does not support`.

R0E240 - Validation messages MUST use declared property names or terms defined by the module interface.

R0E250 - String literal values in validation messages MUST be enclosed in double quotes.

R0E260 - Equivalent constraints MUST use the same template, with changes only to subjects, values, conditions, and collection scope.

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

R0E270 - Lists of three or more alternatives MUST use `x, y, or z`.

R0E280 - Validation messages for combined predicates MUST describe each validated case on a separate line, with exactly one case per line.

R0E290 - Validation messages MUST accurately describe the constraints enforced by the validation code.

## F. Bicep Implementation

### 1. Object Union Types

R0F110 - Unions of object types MUST use `@discriminator`. Each variant MUST declare the discriminator property as a required string literal unique within the union.

R0F120 - Object types created specifically as union variants MUST be named `<UnionType><DiscriminatorValue>`, where `<UnionType>` is the union type name and `<DiscriminatorValue>` is the variant's discriminator value.

### 2. File Structure

R0F210 - Sections MUST appear in this order: Metadata, Scope, Bicep extensions, Imports, Types, Functions, Parameters, Variables, Existing resources, Resources, Extensions, Outputs.

R0F21A - Files MAY omit sections that contain no declarations.

R0F220 - Metadata MUST have no section header.

R0F230 - Section headers after Metadata MUST use block comments, such as `/* PARAMETERS */`.

R0F23A - Sections MAY be divided into subsections using `/* <SECTION> - <SUBSECTION> */` headers.

R0F240 - Bicep `extension` statements MUST appear in the `BICEP EXTENSIONS` section.

R0F250 - Declarations MUST be sorted alphabetically by declared name within each section or subsection.

### 3. Imports

R0F310 - Imports MUST use `import * as <Namespace> from '<path>'`.

R0F31A - Imported symbols MUST be accessed through their import namespace.

### 4. Function Calls

R0F410 - Built-in function calls MUST use their namespace, such as `sys.map` or `az.resourceId`.

### 5. Resource Declarations

R0F510 - Every resource a module provisions or configures MUST have a resource declaration in that module or a composed module.

### 6. Resource References

R0F610 - Each `existing` declaration that references a resource deployed by a module MUST depend on that module through `dependsOn`.

## G. Metadata

R0G010 - Metadata MUST include the author block and module description.

R0G01A - The author block MUST match the following declaration:

```bicep
metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
```

## H. Descriptions

R0H010 - Boolean descriptions MUST start with `Specifies whether <subject> <condition>.`

R0H01A - Boolean descriptions MUST NOT contain `whether or not`, `flag`, or imperative instructions.

R0H020 - Descriptions of properties whose availability or supported values depend on a SKU MUST state the applicable SKU constraint.

R0H02A - When a property can be specified only for certain SKUs, its description MUST append `\r\nAvailable only when <condition>.`, where `<condition>` identifies the applicable SKU values.

R0H02B - When only a specific property value depends on the SKU, its description MUST identify that value and the applicable SKU constraint without implying that other values are unavailable.

R0H030 - Properties containing Entra object, subscription, tenant, or application IDs MUST NOT use the [Azure resource ID description template](azure.md#2-resource-id-descriptions).

## I. Verification

R0I010 - All Bicep files MUST comply with the compiler, linter, and formatter rules configured in [bicepconfig.json](../../src/bicepconfig.json).

R0I01A - Modules MUST pass all checks configured in [bicepconfig.json](../../src/bicepconfig.json).

### 1. Build Requirements

R0I110 - A targeted build MUST include changed files and every Bicep file that directly or transitively imports a changed exported type, function, or variable, or references a changed module interface.

R0I11A - Targeted builds MUST use [Build.ps1](../../tools/Build.ps1) with `-Files` as a PowerShell string array of paths relative to `SourceRoot`, whose default value is `src`.

R0I120 - Full builds MUST omit `-Files`.

### 2. Rule Suppressions

R0I210 - Rule suppressions MUST cover only the Bicep lines that trigger the rule.

R0I220 - Each rule suppression MUST include a comment naming the suppressed rule and explaining why the suppression is necessary.

## J. Compatibility

R0J010 - Consumers MUST pin the Foundation version they use.

R0J020 - Consumers MUST validate affected workloads before adopting a new Foundation version.
