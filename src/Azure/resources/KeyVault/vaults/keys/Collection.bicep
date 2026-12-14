metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions multiple Microsoft.KeyVault/vaults/keys resources for cryptographic key management in a Key Vault.'
metadata kind = 'ResourceChildCollection'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as KeyVaultVaults from '../library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.KeyVault/vaults resource.')
param parentName resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.name

@description('The child key resources.')
@sealed()
param resources {
	keys: KeyVaultVaults.KeyResource[]
}

/* EXISTING RESOURCES */

resource KeyVault_vaults_ 'Microsoft.KeyVault/vaults@2026-05-15' existing = {
	name: parentName
}

/* RESOURCES */

resource KeyVault_vaults_keys_ 'Microsoft.KeyVault/vaults/keys@2026-05-15' = [
	for item in resources.keys: {
		name: item.name
		parent: KeyVault_vaults_
		properties: item.properties
		tags: item.?tags
	}
]
