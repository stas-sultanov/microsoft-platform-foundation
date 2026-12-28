metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/privateDnsZones resource.

Decisions:
- Limit record management to static IPv4 A record sets with an explicit TTL.
- Provision virtual network links in the zone location with separate tags per link.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('An A record.')
@sealed()
type ARecord = {
	@description('The IPv4 address.')
	ipv4Address: string
}

@description('An A record set and its extensions.')
@sealed()
type ARecordSetResourceInput = {
	@description('The extension settings for the record set.')
	@sealed()
	extensions: {
		@description('The authorization settings.')
		@sealed()
		Authorization: {
			@description('The role assignments scoped to the record set.')
			roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
		}?
	}
	@description('The resource name.')
	@minLength(1)
	name: string
	@description('The record set properties.')
	@sealed()
	properties: {
		@description('The list of A records in the record set.')
		aRecords: ARecord[]
		@description('The TTL (time-to-live) of the records in the record set.')
		ttl: int
	}
}

@description('Represents a virtual network link resource.')
@sealed()
type VirtualNetworkLinkResource = {
	@description('The resource name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('Properties of the virtual network link to the Private DNS zone.')
	properties: resourceInput<'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01'>.properties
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
	@description('The A records.')
	A: ARecordSetResourceInput[]
	@description('The virtual network links.')
	virtualNetworkLinks: VirtualNetworkLinkResource[]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(63)
	name: string
	@description('The tags.')
	tags: Common.Tags
}

/* VARIABLES */

@description('The role assignments grouped by A record set, with the record set index retained for scoping.')
var recordSetRoleAssignments = [
	for (recordSet, index) in resources.A: sys.map(
		AuthorizationRoleAssignments.CreateArray(
			Network_privateDnsZones_A_[index].id,
			recordSet.extensions.?Authorization.roleAssignments ?? []
		),
		assignment => {
			assignment: assignment
			index: index
		}
	)
]

/* RESOURCES */

resource Network_privateDnsZones_ 'Microsoft.Network/privateDnsZones@2024-06-01' = {
	location: settings.location
	name: settings.name
	tags: settings.tags
}

resource Network_privateDnsZones_A_ 'Microsoft.Network/privateDnsZones/A@2024-06-01' = [
	for item in resources.A: {
		parent: Network_privateDnsZones_
		name: item.name
		properties: item.properties
	}
]

resource Network_privateDnsZones_virtualNetworkLinks_ 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = [
	for item in resources.virtualNetworkLinks: {
		location: settings.location
		name: item.name
		parent: Network_privateDnsZones_
		properties: item.properties
		tags: item.tags
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_privateDnsZones_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_privateDnsZones_
	}
]

resource Authorization_roleAssignments__Network_privateDnsZones_A_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in sys.flatten(recordSetRoleAssignments): {
		name: item.assignment.name
		properties: item.assignment.properties
		scope: Network_privateDnsZones_A_[item.index]
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_privateDnsZones_
	}
]
