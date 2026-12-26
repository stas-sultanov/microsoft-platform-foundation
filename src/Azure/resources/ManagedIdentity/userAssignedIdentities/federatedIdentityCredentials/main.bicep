metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials resource.

Decisions:
- Match external tokens by issuer and subject rather than a claims expression.
- Require exactly one token audience.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as ManagedIdentityUserAssignedIdentitiesFederatedIdentityCredentials from 'library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.ManagedIdentity/userAssignedIdentities resource.')
@minLength(3)
@maxLength(128)
param parentName string

@description('The resource settings.')
param settings ManagedIdentityUserAssignedIdentitiesFederatedIdentityCredentials.Resource

/* EXISTING RESOURCES */

resource ManagedIdentity_userAssignedIdentities_ 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
	name: parentName
}

/* RESOURCES */

resource ManagedIdentity_userAssignedIdentities_federatedIdentityCredentials_ 'Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials@2024-11-30' = {
	name: settings.name
	parent: ManagedIdentity_userAssignedIdentities_
	properties: settings.properties
}
