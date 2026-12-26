metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.Storage/storageAccounts/queueServices/queues type.'
metadata kind = 'ResourceExtension'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from 'library.bicep'

/* PARAMETERS */

@description('Collection of role assignments.')
param roleAssignments AuthorizationRoleAssignments.ResourceInput[]

@description('The name of the Microsoft.Storage/storageAccounts resource.')
@minLength(3)
@maxLength(24)
param storageAccountName string

@description('The name of the Microsoft.Storage/storageAccounts/queueServices/queues resource.')
@minLength(3)
@maxLength(63)
param storageQueueName string

/* EXISTING RESOURCES */

resource Storage_storageAccounts_ 'Microsoft.Storage/storageAccounts@2026-09-01' existing = {
	name: storageAccountName
	resource queueServices_ 'queueServices' existing = {
		name: 'default'
		resource queues_ 'queues' existing = {
			name: storageQueueName
		}
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Storage_storageAccounts_::queueServices_::queues_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_::queueServices_::queues_
	}
]
