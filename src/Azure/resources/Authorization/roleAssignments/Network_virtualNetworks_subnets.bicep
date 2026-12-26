metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.Network/virtualNetworks/subnets type.'
metadata kind = 'ResourceExtension'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from 'library.bicep'

/* PARAMETERS */

@description('Collection of role assignments.')
param roleAssignments AuthorizationRoleAssignments.ResourceInput[]

@description('The name of the Microsoft.Network/virtualNetworks resource.')
@minLength(2)
@maxLength(64)
param virtualNetworkName string

@description('The name of the Microsoft.Network/virtualNetworks/subnets resource.')
@minLength(1)
@maxLength(80)
param virtualNetworkSubnetName string

/* EXISTING RESOURCES */

resource Network_virtualNetworks_ 'Microsoft.Network/virtualNetworks@2026-05-01' existing = {
	name: virtualNetworkName
	resource subnets_ 'subnets' existing = {
		name: virtualNetworkSubnetName
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_virtualNetworks_::subnets_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworks_::subnets_
	}
]
