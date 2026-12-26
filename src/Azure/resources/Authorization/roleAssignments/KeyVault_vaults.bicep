metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.KeyVault/vaults type.'
metadata kind = 'ResourceExtension'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from 'library.bicep'

/* PARAMETERS */

@description('The name of the Microsoft.KeyVault/vaults resource.')
@minLength(3)
@maxLength(24)
param name string

@description('Collection of role assignments.')
param roleAssignments AuthorizationRoleAssignments.ResourceInput[]

/* EXISTING RESOURCES */

resource KeyVault_vaults_ 'Microsoft.KeyVault/vaults@2026-05-15' existing = {
	name: name
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		KeyVault_vaults_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: KeyVault_vaults_
	}
]
