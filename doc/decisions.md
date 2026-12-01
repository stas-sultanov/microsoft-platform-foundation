# Foundation Decisions

These decisions explain how the Foundation should support business infrastructure, reduce repeated work, and manage change. The [Foundation Conventions](conventions.md) introduce the technical requirements.

1. **Design the Foundation to work for the overwhelming majority of businesses that use Azure.** Provide a set of modules for assembling infrastructure that supports business operations. The Foundation's capabilities and constraints must reflect infrastructure needs shared across businesses.

2. **Make every module deliver concrete value.** Improve the efficiency of infrastructure delivery and maintenance. For example, configuration constraints help prevent mistakes, while coordinated deployment of related resources reduces manual work.

3. **Focus resource modules and specs on one primary resource type.** Resource modules support general-purpose use; specs tailor configurations of the same resource types to specific use cases. Clear responsibilities make changes easier to assess, while specialization avoids unnecessary configuration choices.

4. **Reduce security risks in data access and transfer.** Use centrally managed authentication instead of shared access keys where supported, and require the latest supported security standards for data transfer. This reduces the risk of unauthorized access and data exposure.

5. **Require explicit choices where defaults permit access.** Make a consumer-configurable access setting mandatory, without a default value, when leaving it unspecified would otherwise permit access.

6. **Deliberately exclude obsolete settings and options.** Remove configurations that Microsoft has marked as obsolete or no longer supports, even if they still work or remain available for configuration.

7. **Keep the Foundation current and plan for upgrades.** New versions may change or remove options, even when existing solutions depend on them. Backward compatibility between versions is not guaranteed. Consumers use a fixed version, assess and plan the work an upgrade requires, and test affected solutions before adopting it.
