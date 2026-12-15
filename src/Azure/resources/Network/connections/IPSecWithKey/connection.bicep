metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/connections resource for an IPsec connection using a shared key passed securely from its parent module.
This temporary internal module is used by IPSecWithKey.bicep because Bicep allows getSecret() only when assigning to a module parameter with the @secure() decorator (BCP180).
The Microsoft.Network/connections resource type defines a sharedKeyKeyVaultId property, but it is not available in a generally available or preview API.
Remove this module once getSecret() can be used directly in the resource body of IPSecWithKey.bicep or the sharedKeyKeyVaultId property becomes available.

Decisions:
- The module exists only to pass the shared key securely from the parent module.
- The shared key is supplied through a secure parameter and is not stored in module metadata or resource properties outside the Azure connection resource.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

/* PARAMETERS */

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties, excluding the shared key.')
	properties: resourceInput<'Microsoft.Network/connections@2026-03-01'>.properties
	@description('The tags.')
	tags: Common.Tags
}

@description('The shared key for the connection.')
@secure()
param sharedKey string

/* RESOURCES */

resource Network_connections_ 'Microsoft.Network/connections@2026-03-01' = {
	location: settings.location
	name: settings.name
	properties: {
		...settings.properties
		sharedKey: sharedKey
	}
	tags: settings.tags
}
