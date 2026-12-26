metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/virtualNetworks resource.

Decisions:
- Manage subnets and peerings separately from the virtual network.
- Require a protection plan when DDoS protection is enabled.
- Allow IP allocations alongside the virtual network address space.
- Support BGP communities and summarized gateway prefixes.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* PARAMETERS */

@description('The extensions settings.')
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
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(2)
	@maxLength(64)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.?enableDdosProtection != true || value.?ddosProtectionPlan != null,
		'When enableDdosProtection is true, ddosProtectionPlan must be specified.'
	)
	properties: {
		@description('Address space contains an array of IP address ranges that can be used by subnets in the virtual network.')
		addressSpace: resourceInput<'Microsoft.Network/virtualNetworks@2026-05-01'>.properties.addressSpace?
		@description('The BGP community associated with the virtual network.')
		bgpCommunities: resourceInput<'Microsoft.Network/virtualNetworks@2026-05-01'>.properties.bgpCommunities?
		@description('The DDoS protection plan associated with the virtual network.')
		ddosProtectionPlan: Common.ReferenceById?
		@description('The DHCP options associated with the virtual network.')
		dhcpOptions: resourceInput<'Microsoft.Network/virtualNetworks@2026-05-01'>.properties.dhcpOptions?
		@description('Specifies whether DDoS protection is enabled for all protected resources in the virtual network. Requires: ddosProtectionPlan.')
		enableDdosProtection: bool
		@description('Specifies whether VM protection is enabled for all subnets in the virtual network.')
		enableVmProtection: bool
		@description('The encryption settings for the virtual network.')
		encryption: resourceInput<'Microsoft.Network/virtualNetworks@2026-05-01'>.properties.encryption
		@description('The flow timeout for the virtual network in minutes.')
		flowTimeoutInMinutes: int?
		@description('The IP allocations associated with the virtual network.')
		ipAllocations: Common.ReferenceById[]?
		@description('Specifies whether private endpoint network policies are enabled for the virtual network.')
		privateEndpointVNetPolicies:
			| 'Basic'
			| 'Disabled'
		@description('A configurable list of summarized gateway prefixes advertised for the virtual network.')
		summarizedGatewayPrefixes: resourceInput<'Microsoft.Network/virtualNetworks@2026-05-01'>.properties.summarizedGatewayPrefixes?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_virtualNetworks_ 'Microsoft.Network/virtualNetworks@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_virtualNetworks_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworks_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_virtualNetworks_
	}
]
