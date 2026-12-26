metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.Storage/storageAccounts/blobServices/containers type.'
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

@description('The name of the Microsoft.Storage/storageAccounts/blobServices/containers resource.')
@minLength(3)
@maxLength(63)
param storageContainerName string

/* EXISTING RESOURCES */

resource Storage_storageAccounts_ 'Microsoft.Storage/storageAccounts@2026-09-01' existing = {
	name: storageAccountName
	resource blobServices_ 'blobServices' existing = {
		name: 'default'
		resource containers_ 'containers' existing = {
			name: storageContainerName
		}
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Storage_storageAccounts_::blobServices_::containers_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_::blobServices_::containers_
	}
]
