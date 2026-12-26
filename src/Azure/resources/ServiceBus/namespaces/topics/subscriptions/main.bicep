metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ServiceBus/namespaces/topics/subscriptions resource.

Decisions:
- Provision only the named subscription rules supplied with the subscription.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../../Authorization/roleAssignments/library.bicep'

/* TYPES */

@description('The configuration of a Microsoft.ServiceBus/namespaces/topics/subscriptions/rules resource.')
@sealed()
type RuleResource = {
	@description('The resource name.')
	@minLength(1)
	@maxLength(50)
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.ServiceBus/namespaces/topics/subscriptions/rules@2026-01-01'>.properties
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The name of the parent Microsoft.ServiceBus/namespaces resource.')
@minLength(6)
@maxLength(50)
param parentNamespaceName string

@description('The name of the parent Microsoft.ServiceBus/namespaces/topics resource.')
@minLength(1)
@maxLength(260)
param parentTopicName string

@description('The child resources.')
@sealed()
param resources {
	rules: RuleResource[]
}?

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@minLength(1)
	@maxLength(50)
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.ServiceBus/namespaces/topics/subscriptions@2026-01-01'>.properties
}

/* EXISTING RESOURCES */

resource ServiceBus_namespaces_ 'Microsoft.ServiceBus/namespaces@2026-01-01' existing = {
	name: parentNamespaceName
	resource topics_ 'topics' existing = {
		name: parentTopicName
	}
}

/* RESOURCES */

resource ServiceBus_namespaces_topics_subscriptions_ 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2026-01-01' = {
	name: settings.name
	parent: ServiceBus_namespaces_::topics_
	properties: settings.properties
}

resource ServiceBus_namespaces_topics_subscriptions_rules_ 'Microsoft.ServiceBus/namespaces/topics/subscriptions/rules@2026-01-01' = [
	for item in resources.?rules ?? []: {
		name: item.name
		parent: ServiceBus_namespaces_topics_subscriptions_
		properties: item.properties
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		ServiceBus_namespaces_topics_subscriptions_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: ServiceBus_namespaces_topics_subscriptions_
	}
]
