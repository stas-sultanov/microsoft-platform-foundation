metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ServiceBus/namespaces/topics resource.

Decisions:
- Provision subscriptions separately from the topic.
- Leave topic behavior and size limits at service defaults unless explicitly configured.
- Allow automatic deletion after at least five minutes of inactivity.
- Allow a custom duplicate detection window.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../Authorization/roleAssignments/library.bicep'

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
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@minLength(1)
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The ISO 8601 idle interval after which the topic is automatically deleted. The minimum duration is 5 minutes.')
		@validate(
			value =>
				value == null || sys.dateTimeToEpoch(sys.dateTimeAdd(
					'1970-01-01T00:00:00Z',
					value!
				)) >= 300,
			'When autoDeleteOnIdle is specified, autoDeleteOnIdle must be at least 5 minutes.'
		)
		autoDeleteOnIdle: string?
		@description('The default ISO 8601 message time-to-live value.')
		defaultMessageTimeToLive: string?
		@description('The ISO 8601 duration of the duplicate detection history.')
		duplicateDetectionHistoryTimeWindow: string?
		@description('Specifies whether server-side batched operations are enabled.')
		enableBatchedOperations: bool?
		@description('Specifies whether the topic is partitioned across message brokers.')
		enablePartitioning: bool?
		@description('The maximum message payload size in kilobytes.\r\nAvailable only when the parent namespace SKU is "Premium".')
		maxMessageSizeInKilobytes: int?
		@description('The maximum size of the topic in megabytes.')
		maxSizeInMegabytes: int?
		@description('Specifies whether the topic requires duplicate detection.')
		requiresDuplicateDetection: bool?
		@description('The desired operational status of the topic: Active, Disabled, SendDisabled, or ReceiveDisabled.')
		status:
			| 'Active'
			| 'Disabled'
			| 'SendDisabled'
			| 'ReceiveDisabled'
			| null
		@description('Specifies whether the topic supports ordering.')
		supportOrdering: bool?
		@description('User metadata associated with the topic.')
		userMetadata: string?
	}
}

/* EXISTING RESOURCES */

resource ServiceBus_namespaces_ 'Microsoft.ServiceBus/namespaces@2026-01-01' existing = {
	name: parentName
}

/* RESOURCES */

resource ServiceBus_namespaces_topics_ 'Microsoft.ServiceBus/namespaces/topics@2026-01-01' = {
	name: settings.name
	parent: ServiceBus_namespaces_
	properties: settings.properties
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		ServiceBus_namespaces_topics_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: ServiceBus_namespaces_topics_
	}
]
