metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Storage/storageAccounts/blobServices/containers resource.

Decisions:
- Create the container under the storage account's default Blob service.
- Allow a single default immutability policy as a child resource.
- Support version-level immutability independently of the container policy.
- Allow at most one NFSv3 squash mode at a time.
- Accept container metadata as string key-value pairs.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../../Authorization/roleAssignments/library.bicep'

/* TYPES */

@description('The configuration of a Microsoft.Storage/storageAccounts/blobServices/containers/immutabilityPolicies resource.')
@sealed()
type ImmutabilityPolicyResource = {
	@description('The name.')
	name: 'default'
	@description('The immutability policy properties.')
	properties: resourceInput<'Microsoft.Storage/storageAccounts/blobServices/containers/immutabilityPolicies@2026-09-01'>.properties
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

@description('The name of the parent Microsoft.Storage/storageAccounts resource.')
@minLength(3)
@maxLength(24)
param parentStorageAccountName string

@description('The child resources.')
@sealed()
param resources {
	immutabilityPolicies: [
		ImmutabilityPolicyResource
	]
}?

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@maxLength(63)
	@minLength(3)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.?enableNfsV3AllSquash != true || value.?enableNfsV3RootSquash != true,
		'At most one of enableNfsV3AllSquash or enableNfsV3RootSquash may be true.'
	)
	properties: {
		@description('Specifies whether NFSv3 all squash is enabled on the container. Cannot be true when enableNfsV3RootSquash is true.')
		enableNfsV3AllSquash: bool?
		@description('Specifies whether NFSv3 root squash is enabled on the container. Cannot be true when enableNfsV3AllSquash is true.')
		enableNfsV3RootSquash: bool?
		@description('The version-level immutability settings for the container.')
		immutableStorageWithVersioning: resourceInput<'Microsoft.Storage/storageAccounts/blobServices/containers@2026-09-01'>.properties.immutableStorageWithVersioning?
		@description('The container metadata.')
		metadata: {
			@description('A metadata value keyed by its name.')
			*: string
		}?
	}
}

/* EXISTING RESOURCES */

resource Storage_storageAccounts_ 'Microsoft.Storage/storageAccounts@2026-09-01' existing = {
	name: parentStorageAccountName

	resource blobServices_ 'blobServices' existing = {
		name: 'default'
	}
}

/* RESOURCES */

resource Storage_storageAccounts_blobServices_containers_ 'Microsoft.Storage/storageAccounts/blobServices/containers@2026-09-01' = {
	name: settings.name
	parent: Storage_storageAccounts_::blobServices_
	properties: settings.properties

	resource immutabilityPolicies_ 'immutabilityPolicies' = if (resources.?immutabilityPolicies != null) {
		name: resources!.immutabilityPolicies[0].name
		properties: resources!.immutabilityPolicies[0].properties
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Storage_storageAccounts_blobServices_containers_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_blobServices_containers_
	}
]
