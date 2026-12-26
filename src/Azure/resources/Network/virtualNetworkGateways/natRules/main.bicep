metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/virtualNetworkGateways/natRules resource.

Decisions:
- Provision a single NAT rule independently of gateway configuration.
- Accept the gateway NAT rule properties without translating the address mappings.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as NetworkVirtualNetworkGatewaysNatRules from 'library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.Network/virtualNetworkGateways resource.')
@minLength(1)
@maxLength(80)
param parentName string

@description('The resource settings.')
param settings NetworkVirtualNetworkGatewaysNatRules.Resource

/* EXISTING RESOURCES */

resource Network_virtualNetworkGateways_ 'Microsoft.Network/virtualNetworkGateways@2026-05-01' existing = {
	name: parentName
}

/* RESOURCES */

resource Network_virtualNetworkGateways_natRules_ 'Microsoft.Network/virtualNetworkGateways/natRules@2026-05-01' = {
	name: settings.name
	parent: Network_virtualNetworkGateways_
	properties: settings.properties
}
