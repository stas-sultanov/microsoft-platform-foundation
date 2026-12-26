metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials resources.'
metadata kind = 'Library'

/* TYPES */

@description('An audience accepted in an external token.')
@minLength(1)
@maxLength(600)
type Audience = string

@description('The configuration of a Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials resource.')
@export()
@sealed()
type Resource = {
	@description('The name.')
	@minLength(3)
	@maxLength(120)
	name: string
	@description('The properties.')
	@sealed()
	properties: {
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
}
