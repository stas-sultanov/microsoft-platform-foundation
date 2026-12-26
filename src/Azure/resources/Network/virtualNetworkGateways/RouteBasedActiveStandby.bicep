metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/virtualNetworkGateways resource for active-standby site-to-site and VNet-to-VNet connectivity.

Decisions:
- Use a route-based VPN gateway in active-standby mode.
- Require one gateway IP configuration with a public IP on the gateway subnet.
- Bind custom BGP peering addresses to that IP configuration.
- Allocate private IP addresses dynamically in GatewaySubnet.
- Limit gateway SKUs to the VpnGw AZ family.
- Use the SKU name as the gateway tier.
- Require explicit choices for BGP and BGP route translation for NAT.
- Preserve existing NAT rules when updating the gateway.
- Apply optional NAT rules sequentially on VpnGw2AZ and higher tiers.
- Support static maintenance assignments at the gateway scope.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

import * as MaintenanceConfigurationAssignments from '../../Maintenance/configurationAssignments/library.bicep'

import * as NetworkVirtualNetworkGateways from 'library.bicep'

import * as NetworkVirtualNetworkGatewaysNatRules from 'natRules/library.bicep'

/* PARAMETERS */

@description('The extension resource settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
	@sealed()
	Maintenance: {
		configurationAssignments: MaintenanceConfigurationAssignments.StaticResource[]
	}
}

@description('The child resources.')
@sealed()
param resources {
	@description('The VPN gateway NAT rules. Nonempty rules require VpnGw2AZ or higher.')
	@validate(
		value =>
			settings.properties.sku.name != 'VpnGw1AZ' || sys.empty(value),
		'When settings.properties.sku.name is "VpnGw1AZ", natRules must be empty.'
	)
	natRules: NetworkVirtualNetworkGatewaysNatRules.Resource[]?
}?

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The BGP speaker settings.')
		@sealed()
		bgpSettings: {
			@description('The BGP autonomous system number.')
			@minValue(1)
			@maxValue(4294967294)
			asn: int?
			@description('BGP peering addresses for the gateway IP configuration.')
			bgpPeeringAddresses: [
				NetworkVirtualNetworkGateways.IPConfigurationBgpPeeringAddress
			]?
		}?
		@description('Specifies whether BGP is enabled.')
		enableBgp: bool
		@description('Specifies whether BGP routes are translated using NAT.')
		enableBgpRouteTranslationForNat: bool
		@description('IP configuration.')
		ipConfigurations: [
			@description('The IP configuration for the gateway instance 0.')
			NetworkVirtualNetworkGateways.IPConfiguration
		]
		@description('The SKU.')
		@sealed()
		sku: {
			@description('The VPN gateway SKU name.')
			name:
				| 'VpnGw1AZ'
				| 'VpnGw2AZ'
				| 'VpnGw3AZ'
				| 'VpnGw4AZ'
				| 'VpnGw5AZ'
		}
	}
	@description('The resource tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_virtualNetworkGateways_ 'Microsoft.Network/virtualNetworkGateways@2026-05-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		activeActive: false
		bgpSettings: settings.properties.?bgpSettings == null
			? null
			: {
					asn: settings.properties.?bgpSettings.asn
					bgpPeeringAddresses: settings.properties.?bgpSettings.?bgpPeeringAddresses == null
						? null
						: [
								NetworkVirtualNetworkGateways.CreateBgpPeeringAddress(
									settings.name,
									settings.properties.ipConfigurations[0].name,
									settings.properties.bgpSettings!.bgpPeeringAddresses![0].customBgpIpAddresses
								)
							]
				}
		enableBgp: settings.properties.enableBgp
		enableBgpRouteTranslationForNat: settings.properties.enableBgpRouteTranslationForNat
		gatewayType: 'Vpn'
		ipConfigurations: [
			settings.properties.ipConfigurations[0]
		]
		// Parent updates can reset separately deployed NAT rules; pass existing rules back inline before deploying child updates.
		natRules: this.existingResource().?properties.natRules
		sku: {
			name: settings.properties.sku.name
			tier: settings.properties.sku.name
		}
		vpnType: 'RouteBased'
	}
	tags: settings.tags
}

// NAT rule writes update the same gateway, so deploy them one at a time.
@batchSize(1)
resource Network_virtualNetworkGateways_natRules_ 'Microsoft.Network/virtualNetworkGateways/natRules@2026-05-01' = [
	for item in resources.?natRules ?? []: {
		name: item.name
		parent: Network_virtualNetworkGateways_
		properties: item.properties
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_virtualNetworkGateways_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworkGateways_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworkGateways_
	}
]

resource Maintenance_configurationAssignments_ 'Microsoft.Maintenance/configurationAssignments@2023-04-01' = [
	for item in extensions.Maintenance.configurationAssignments: {
		location: settings.location
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworkGateways_
	}
]
