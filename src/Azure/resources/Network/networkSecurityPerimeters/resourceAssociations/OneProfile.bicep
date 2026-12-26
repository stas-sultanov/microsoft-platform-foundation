metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions Microsoft.Network/networkSecurityPerimeters/resourceAssociations resources for associating resources with one existing profile.'
metadata kind = 'ResourceChildCollection'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as NetworkNetworkSecurityPerimetersResourceAssociations from 'library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.Network/networkSecurityPerimeters resource.')
@minLength(1)
@maxLength(80)
param parentName string

@description('The name of the Microsoft.Network/networkSecurityPerimeters/profiles resource under the parent perimeter specified by parentName.')
@minLength(1)
@maxLength(80)
param parentProfileName string

@description('The child resources.')
@sealed()
param resources {
	@description('The collection of resource associations.')
	resourceAssociations: NetworkNetworkSecurityPerimetersResourceAssociations.ResourceInput[]
}

/* EXISTING RESOURCES */

resource Network_networkSecurityPerimeters_ 'Microsoft.Network/networkSecurityPerimeters@2026-05-01' existing = {
	name: parentName
}

resource Network_networkSecurityPerimeters_profiles_ 'Microsoft.Network/networkSecurityPerimeters/profiles@2026-05-01' existing = {
	name: parentProfileName
	parent: Network_networkSecurityPerimeters_
}

/* RESOURCES */

resource Network_networkSecurityPerimeters_resourceAssociations_ 'Microsoft.Network/networkSecurityPerimeters/resourceAssociations@2026-05-01' = [
	for item in resources.resourceAssociations: {
		name: item.name
		parent: Network_networkSecurityPerimeters_
		properties: {
			...item.properties
			profile: {
				id: Network_networkSecurityPerimeters_profiles_.id
			}
		}
	}
]
