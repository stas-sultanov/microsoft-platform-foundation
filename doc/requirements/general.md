This document defines general requirements for all Foundation components.
Shared terminology, requirement identifiers, and guidance on applicability are provided in [Foundation Conventions](../conventions.md).

## Contents <!-- omit from toc -->

- [A. Supported Configurations](#a-supported-configurations)
- [B. Module Metadata](#b-module-metadata)
- [C. Security Baseline](#c-security-baseline)
- [D. Foundation Version Adoption](#d-foundation-version-adoption)
- [E. Module Parameters](#e-module-parameters)
- [F. Input Constraints](#f-input-constraints)
- [G. Validation Messages](#g-validation-messages)
- [H. Types](#h-types)
	- [1. Type Selection](#1-type-selection)
	- [2. Type Names](#2-type-names)
	- [3. Type Definitions](#3-type-definitions)
	- [4. Object Union Types](#4-object-union-types)
- [I. Descriptions](#i-descriptions)
- [J. Bicep Implementation](#j-bicep-implementation)
	- [1. File Structure](#1-file-structure)
	- [2. Imports](#2-imports)
	- [3. Function Calls](#3-function-calls)
	- [4. Resource Declarations](#4-resource-declarations)
	- [5. Resource References](#5-resource-references)
- [K. Verification](#k-verification)
	- [1. Build Requirements](#1-build-requirements)
	- [2. Rule Suppressions](#2-rule-suppressions)

## A. Supported Configurations

R0A010 - Modules MUST NOT expose or deploy properties or configurations documented by Microsoft as deprecated, retired, or unsupported, even when present in the API schema.

## B. Module Metadata

R0B010 - Metadata MUST include the author block and module description.

R0B01A - The author block MUST match the following declaration:

```bicep
metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
```

## C. Security Baseline

R0C010 - Modules MUST explicitly set security settings whose values are fixed by applicable Foundation requirements or a documented stricter module-specific decision.

R0C020 - Modules MUST expose supported, configurable security settings that they do not fix.

R0C030 - Exposed security settings MUST be explicitly specified when applicable, MUST NOT be specified when inapplicable, and MUST NOT have default values.

R0C040 - Modules MUST NOT expose or configure Private Link or private-endpoint settings for access to Azure or Entra control-plane endpoints; that connectivity MUST be managed outside Foundation modules.

## D. Foundation Version Adoption

R0D010 - Consumers MUST pin the Foundation version they use.

R0D020 - Consumers MUST validate affected workloads before adopting a new Foundation version.

## E. Module Parameters

R0E010 - Modules without exactly one primary resource MAY use domain-specific parameters.

## F. Input Constraints

R0F010 - Modules MUST use Bicep types and decorators to express input constraints wherever possible.

R0F01A - Modules MUST use template validation for input constraints that Bicep types and decorators cannot express, except as specified in R0F01B.

R0F01B - Modules MUST NOT implement custom validation of string formats or patterns.

R0F020 - Modules MUST reject inputs that violate applicable Foundation requirements or their documented module-specific requirements.

R0F030 - Parameter default values MUST satisfy applicable Foundation requirements and the parameter's declared constraints.

R0F040 - `@validate()` MUST target the parameter or property that owns the invariant.

R0F04A - Conditions for one invariant MUST be combined in one predicate.

R0F050 - Constraints intrinsic to a user-defined type property MUST be expressed only by decorators on that property.

## G. Validation Messages

R0G010 - Validation messages MUST use declarative English, start with an uppercase letter or a case-sensitive identifier, and end with a period.

R0G020 - Validation messages MUST use the applicable template below.

R0G02A - Messages for unlisted constraints MUST use `<subject> must <constraint>.` or `<subject> must not <constraint>.` For conditional constraints, these templates MUST be preceded by `When <condition>, `.

R0G02B - Each conditional sentence MUST state its condition once, before the constraints.

R0G030 - Validation messages MUST NOT use the imperative verbs `Supply` or `Provide`, or the phrases `requires`, `is required`, `cannot`, or `does not support`.

R0G040 - Validation messages MUST use declared property names or terms defined by the module interface.

R0G050 - String literal values in validation messages MUST be enclosed in double quotes.

R0G060 - Equivalent constraints MUST use the same template, with changes only to subjects, values, conditions, and collection scope.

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

R0G070 - Lists of three or more alternatives MUST use `x, y, or z`.

R0G080 - Validation messages for combined predicates MUST use one sentence per case, with each sentence on a separate line.

R0G08A - All constraints that apply under the same condition form one case. Each independent unconditional constraint forms a separate case.

R0G090 - Validation messages MUST accurately describe the constraints enforced by the validation code.

## H. Types

### 1. Type Selection

R0H110 - Parameters and user-defined object properties MUST declare explicit types other than `any`.

R0H11A - Resource-setting objects MUST declare explicit value types for all accepted properties, including map entries.

R0H120 - Modules MUST NOT use `resourceInput` unless the selected type is a closed union of literals, an object type with named properties, or an array of either.

### 2. Type Names

R0H210 - Types named with the `Input` suffix MUST represent values that require translation or completion in a helper or resource declaration.

R0H21A - The `Input` suffix MUST follow `Resource` or `Properties`, optionally preceded by a resource or scenario name.

R0H21B - Types for nested configuration, domain values, references, or union variants MUST NOT end in `Input`.

### 3. Type Definitions

R0H310 - Custom object types declaring only named properties MUST use `@sealed()` at every nesting level, including custom object types used as map values.

R0H320 - Object types that use `*:` to declare maps MUST remain open.

R0H330 - Custom object types used as array items MUST be declared separately as named types.

### 4. Object Union Types

R0H410 - Unions of object types MUST use `@discriminator`. Each variant MUST declare the discriminator property as a required string literal unique within the union.

R0H420 - Object types created specifically as union variants MUST be named `<UnionType><DiscriminatorValue>`. The discriminator value MAY be normalized to PascalCase, omitting a common namespace prefix and rendering comma-separated values with `And`.

## I. Descriptions

R0I010 - Boolean descriptions MUST start with `Specifies whether <subject> <condition>.`

R0I01A - Boolean descriptions MUST NOT contain `whether or not`, `flag`, or imperative instructions.

R0I020 - Descriptions of properties whose availability or supported values depend on a SKU MUST state the applicable SKU constraint.

R0I02A - When a property can be specified only for certain SKUs, its description MUST append `\r\nAvailable only when <condition>.`, where `<condition>` identifies the applicable SKU values.

R0I02B - When only a specific property value depends on the SKU, its description MUST identify that value and the applicable SKU constraint without implying that other values are unavailable.

R0I030 - Properties containing Entra object, subscription, tenant, or application IDs MUST NOT use the [Azure resource ID description template](azure.md#2-resource-id-descriptions).

## J. Bicep Implementation

### 1. File Structure

R0J110 - Sections MUST appear in this order: Metadata, Scope, Bicep extensions, Imports, Types, Functions, Parameters, Variables, Existing resources, Resources, Extensions, Outputs.

R0J11A - Files MAY omit sections that contain no declarations.

R0J120 - Metadata MUST have no section header.

R0J130 - Section headers after Metadata MUST use block comments, such as `/* PARAMETERS */`.

R0J13A - Sections MAY be divided into subsections using `/* <SECTION> - <SUBSECTION> */` headers.

R0J140 - Bicep `extension` statements MUST appear in the `BICEP EXTENSIONS` section.

R0J150 - Declarations MUST be sorted alphabetically by declared name within each section or subsection.

### 2. Imports

R0J210 - Imports MUST use `import * as <Namespace> from '<path>'`.

R0J21A - Imported symbols MUST be accessed through their import namespace.

### 3. Function Calls

R0J310 - Built-in function calls MUST use their namespace, such as `sys.map` or `az.resourceId`.

### 4. Resource Declarations

R0J410 - Every resource a module provisions or configures MUST have a resource declaration in that module or a composed module.

### 5. Resource References

R0J510 - Each `existing` declaration that references a resource deployed by a module MUST depend on that module through `dependsOn`.

## K. Verification

R0K010 - All Bicep files, including modules, MUST pass every compiler, linter, formatter, and other check configured in [bicepconfig.json](../../src/bicepconfig.json).

### 1. Build Requirements

R0K110 - A targeted build MUST include changed files and every Bicep file that directly or transitively imports a changed exported type, function, or variable, or references a changed module interface.

R0K11A - Targeted builds MUST use [Build.ps1](../../tools/Build.ps1) with `-Files` as a PowerShell string array of paths relative to `SourceRoot`, whose default value is `src`.

R0K120 - Full builds MUST omit `-Files`.

### 2. Rule Suppressions

R0K210 - Rule suppressions MUST cover only the Bicep lines that trigger the rule.

R0K220 - Each rule suppression MUST include a comment naming the suppressed rule and explaining why the suppression is necessary
