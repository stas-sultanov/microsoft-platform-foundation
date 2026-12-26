metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ManagedIdentity/userAssignedIdentities resource.

Decisions:
- Require an explicit identity isolation scope.
- Provision optional federated identity credentials one at a time in the supplied order.
- Reject duplicate credential names regardless of case.
- Require a unique issuer and subject pair for each credential.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as ManagedIdentityUserAssignedIdentitiesFederatedIdentityCredentials from 'federatedIdentityCredentials/library.bicep'

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The child resources.')
@sealed()
param resources {
	@description('The federated identity credentials.')
	@maxLength(20)
	@validate(
		value =>
			Common.ContainsUniqueStrings(sys.map(
				value,
				credential =>
					sys.toLower(credential.name)
			)) && Common.ContainsUniqueStrings(sys.map(
				value,
				credential =>
					sys.string([
						credential.properties.issuer
						credential.properties.subject
					])
			)),
		'federatedIdentityCredentials.name must be unique within federatedIdentityCredentials, ignoring case.\r\nThe combination of federatedIdentityCredentials.properties.issuer and federatedIdentityCredentials.properties.subject must be unique within federatedIdentityCredentials.'
	)
	federatedIdentityCredentials: ManagedIdentityUserAssignedIdentitiesFederatedIdentityCredentials.Resource[]
}?

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(3)
	@maxLength(128)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The regional restrictions on assignment.')
		isolationScope:
			| 'None'
			| 'Regional'
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource ManagedIdentity_userAssignedIdentities_ 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' = {
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

@batchSize(1)
resource ManagedIdentity_userAssignedIdentities_federatedIdentityCredentials_ 'Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials@2024-11-30' = [
	for item in resources.?federatedIdentityCredentials ?? []: {
		name: item.name
		parent: ManagedIdentity_userAssignedIdentities_
		properties: item.properties
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		ManagedIdentity_userAssignedIdentities_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: ManagedIdentity_userAssignedIdentities_
	}
]
