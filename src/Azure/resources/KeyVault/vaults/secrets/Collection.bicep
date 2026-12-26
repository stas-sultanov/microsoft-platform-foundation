metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions multiple Microsoft.KeyVault/vaults/secrets resources for secret management in a Key Vault.'
metadata kind = 'ResourceChildCollection'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

/* TYPES */

@description('The configuration of a Microsoft.KeyVault/vaults/secrets resource.')
@sealed()
type Resource = {
	@description('The name.')
	@minLength(1)
	@maxLength(127)
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.KeyVault/vaults/secrets@2026-05-15'>.properties
	@description('The tags.')
	tags: Common.Tags?
}

/* PARAMETERS */

@description('The name of the parent Microsoft.KeyVault/vaults resource.')
@minLength(3)
@maxLength(24)
param parentName string

@description('The child secret resources.')
@secure()
@sealed()
param resources {
	secrets: Resource[]
}

/* EXISTING RESOURCES */

resource KeyVault_vaults_ 'Microsoft.KeyVault/vaults@2026-05-15' existing = {
	name: parentName
}

/* RESOURCES */

resource KeyVault_vaults_secrets_ 'Microsoft.KeyVault/vaults/secrets@2026-05-15' = [
	for item in resources.secrets: {
		name: item.name
		parent: KeyVault_vaults_
		properties: item.properties
		tags: item.?tags
	}
]
