metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Network/dnsResolverPolicies resource with extensions.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('DNS security rule resource configuration.')
@sealed()
type DnsSecurityRuleResource = {
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.Network/dnsResolverPolicies/dnsSecurityRules@2025-05-01'>.properties
	@description('The tags.')
	tags: resourceInput<'Microsoft.Network/dnsResolverPolicies/dnsSecurityRules@2025-05-01'>.tags
}

@description('Virtual network link resource configuration.')
@sealed()
type VirtualNetworkLinkResource = {
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.Network/dnsResolverPolicies/virtualNetworkLinks@2025-05-01'>.properties
	@description('The tags.')
	tags: resourceInput<'Microsoft.Network/dnsResolverPolicies/virtualNetworkLinks@2025-05-01'>.tags
}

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

@description('The child resources.')
@sealed()
param resources {
	@description('The DNS security rules.')
	dnsSecurityRules: DnsSecurityRuleResource[]
	@description('The virtual network links.')
	virtualNetworkLinks: VirtualNetworkLinkResource[]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	name: resourceInput<'Microsoft.Network/dnsResolverPolicies@2025-05-01'>.name
	@description('The tags.')
	tags: resourceInput<'Microsoft.Network/dnsResolverPolicies@2025-05-01'>.tags
}

/* RESOURCES */

resource Network_dnsResolverPolicies_ 'Microsoft.Network/dnsResolverPolicies@2025-05-01' = {
	location: settings.location
	name: settings.name
	tags: settings.tags
}

resource Network_dnsResolverPolicies_dnsSecurityRules_ 'Microsoft.Network/dnsResolverPolicies/dnsSecurityRules@2025-05-01' = [
	for item in resources.dnsSecurityRules: {
		location: settings.location
		name: item.name
		parent: Network_dnsResolverPolicies_
		properties: item.properties
		tags: item.tags
	}
]

resource Network_dnsResolverPolicies_virtualNetworkLinks_ 'Microsoft.Network/dnsResolverPolicies/virtualNetworkLinks@2025-05-01' = [
	for item in resources.virtualNetworkLinks: {
		location: settings.location
		name: item.name
		parent: Network_dnsResolverPolicies_
		properties: item.properties
		tags: item.tags
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_dnsResolverPolicies_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_dnsResolverPolicies_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_dnsResolverPolicies_
	}
]
