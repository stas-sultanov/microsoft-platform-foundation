metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/dnsResolvers resource.

Decisions:
- Manage inbound and outbound endpoints as separate child collections.
- Use the resolver location for all endpoints and allow individual endpoint tags.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('Inbound endpoint resource configuration.')
@sealed()
type InboundEndpointResource = {
	@description('The resource name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('Properties of the inbound endpoint.')
	properties: resourceInput<'Microsoft.Network/dnsResolvers/inboundEndpoints@2025-05-01'>.properties
	@description('The tags.')
	tags: Common.Tags
}

@description('Outbound endpoint resource configuration.')
@sealed()
type OutboundEndpointResource = {
	@description('The resource name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('Properties of the outbound endpoint.')
	properties: resourceInput<'Microsoft.Network/dnsResolvers/outboundEndpoints@2025-05-01'>.properties
	@description('The tags.')
	tags: Common.Tags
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
	@description('The inbound endpoints.')
	inboundEndpoints: InboundEndpointResource[]
	@description('The outbound endpoints.')
	outboundEndpoints: OutboundEndpointResource[]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	properties: resourceInput<'Microsoft.Network/dnsResolvers@2025-05-01'>.properties
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_dnsResolvers_ 'Microsoft.Network/dnsResolvers@2025-05-01' = {
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

resource Network_dnsResolvers_inboundEndpoints_ 'Microsoft.Network/dnsResolvers/inboundEndpoints@2025-05-01' = [
	for item in resources.inboundEndpoints: {
		location: settings.location
		name: item.name
		parent: Network_dnsResolvers_
		properties: item.properties
		tags: item.tags
	}
]

resource Network_dnsResolvers_outboundEndpoints_ 'Microsoft.Network/dnsResolvers/outboundEndpoints@2025-05-01' = [
	for item in resources.outboundEndpoints: {
		location: settings.location
		name: item.name
		parent: Network_dnsResolvers_
		properties: item.properties
		tags: item.tags
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_dnsResolvers_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_dnsResolvers_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_dnsResolvers_
	}
]
