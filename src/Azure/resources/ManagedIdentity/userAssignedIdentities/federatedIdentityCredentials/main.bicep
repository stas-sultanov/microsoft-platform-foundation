metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials resource.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* TYPES */

@description('An audience accepted in an external token.')
@minLength(1)
@maxLength(600)
type Audience = string

@description('The federated identity credential properties.')
@sealed()
type FederatedIdentityCredentialProperties = {
	@description('The audience accepted in an external token.')
	@minLength(1)
	@maxLength(1)
	audiences: Audience[]
	@description('The URL of the trusted issuer.')
	@minLength(1)
	@maxLength(600)
	issuer: string
	@description('The identifier of the external identity.')
	@minLength(1)
	@maxLength(600)
	subject: string
}

/* PARAMETERS */

@description('The name of the parent Microsoft.ManagedIdentity/userAssignedIdentities resource.')
@minLength(3)
@maxLength(128)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@minLength(3)
	@maxLength(120)
	name: string
	@description('The properties.')
	properties: FederatedIdentityCredentialProperties
}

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
