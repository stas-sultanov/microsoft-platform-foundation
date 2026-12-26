# Microsoft Platform Foundation

[![Check](https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/check.yml/badge.svg)][github_workflow_check]
[![CodeQL](https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/github-code-scanning/codeql/badge.svg)][github_workflow_code_ql]
[![Copilot Review](https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/agents/copilot-pull-request-reviewer/badge.svg)][github_workflow_copilot_review]
[![Release](https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/release.yml/badge.svg)][github_workflow_release]

Microsoft Platform Foundation is a collection of reusable infrastructure modules for Microsoft Azure and Microsoft Entra, designed to help businesses assemble infrastructure faster, make it easier to maintain, and reduce security and operational risks.

It addresses infrastructure needs shared by the overwhelming majority of businesses that use Azure. The collection includes general-purpose modules, specializations for specific use cases, and compositions that deploy related resources together. Modules enforce configuration constraints, apply security controls, and validate inputs to reduce repeated engineering work and configuration errors.

## Bicep Compatibility

The Foundation uses Bicep CLI features and Azure resource type definitions from the version below.

Bicep CLI version: [0.50.24](https://github.com/Azure/bicep/releases/tag/v0.50.24).

## Documentation

- [Foundation Decisions](doc/decisions.md): business goals, design decisions, and scope.
- [Foundation Conventions](doc/conventions.md): requirement documents, terminology, and applicability.
- [General Requirements](doc/requirements/general.md): requirements for all Foundation components.
- [Azure Requirements](doc/requirements/azure.md): additional requirements for Azure components.
- [Entra Requirements](doc/requirements/entra.md): additional requirements for Entra components.
- [Tools](tools/readme.md): scripts for building, formatting, publishing, and synchronizing API versions.

## What Would It Cost to Build This?

This foundation has been developed and continuously refined by a single engineer over the years.

The greatest challenge is not the implementation itself but **the vision and original ideas** behind it.

Curious what it would take to build an equivalent foundation from scratch?

**[Prompt paid ChatGPT to independently estimate the development effort and cost][chatgpt_prompt_cost_estimate]**

## About the Author

Authored and maintained by [Stas Sultanov][linked_in_profile].

Support the author if this library benefits your business.

[![Donate via PayPal](https://www.paypalobjects.com/en_US/i/btn/btn_donate_LG.gif)][paypal_donation]

[chatgpt_prompt_cost_estimate]: https://chatgpt.com/?q=Review+the+code+and+documentation+at+https:%2F%2Fgithub.com%2Fstas-sultanov%2Fmicrosoft-platform-foundation.%0A%0AIndependently+estimate+the+effort+and+cost+to+design+and+build+an+equivalent+foundation+from+scratch.+Treat+all+of+this+work+as+research+and+development+(R%26D):+this+is+a+unique+foundation+with+original+architecture+and+ideas,+not+a+routine+implementation+or+straightforward+assembly+of+existing+modules.+Account+for+the+research,+experimentation,+security,+engineering,+and+validation+involved.+Use+bottom-up+estimation+based+on+actual+module+complexity.%0A%0AReturn+only:%0A%0A1.+Effort:+Person-hours+by+workstream+and+seniority,+plus+total.%0A2.+Cost:+Low%2Fbase%2Fhigh+estimates+for+Europe+(EUR)+and+US+(USD),+using+current+cited+rates.%0A3.+Details:+A+clickable+follow-up:+%22Provide+me+with+more+details%22.%0A
[github_workflow_check]: https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/check.yml
[github_workflow_code_ql]: https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/github-code-scanning/codeql
[github_workflow_copilot_review]: https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/agents/copilot-pull-request-reviewer
[github_workflow_release]: https://github.com/stas-sultanov/microsoft-platform-foundation/actions/workflows/release.yml
[linked_in_profile]: https://www.linkedin.com/in/stas-sultanov
[paypal_donation]: https://www.paypal.com/cgi-bin/webscr?cmd=_s-xclick&hosted_button_id=K2DPD6J3DJ2FN
