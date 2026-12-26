metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/privateEndpoints resource for an automatically approved private endpoint.

Decisions:
- Use automatic approval for the Private Link connection.
- Use pay-as-you-go billing.
- Require exactly one Private Link service connection with a single group ID.
- Require a custom name for the Azure-managed network interface.
- Allow explicit private IP assignments by group and member.
- Limit application security group membership to IPv4 endpoints.
- Allow at most one private DNS zone group with unique zone and configuration names regardless of case.
- Export metrics only from the Azure-managed network interface.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('An automatic connection request to one Private Link resource.')
@sealed()
type AutoApprovePrivateLinkServiceConnection = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The ID(s) of the group(s) obtained of the target resource.')
		@maxLength(1)
		@validate(
			value =>
				sys.empty(value) || sys.empty(sys.filter(
					value,
					item =>
						sys.empty(sys.trim(item))
				)),
			'groupIds must contain only nonempty group IDs that are not whitespace-only.'
		)
		groupIds: string[]
		@description('The ID of the target resource.')
		privateLinkServiceId: string
	}
}

@description('A static IP configuration of the private endpoint.')
@sealed()
type IPConfiguration = {
	@description('The IP configuration name.')
	@minLength(1)
	name: string
	@description('The static IP configuration properties.')
	@sealed()
	properties: {
		@description('The target service group ID associated with the IP address.')
		@minLength(1)
		groupId: string
		@description('The target service member name associated with the IP address.')
		@minLength(1)
		memberName: string
		@description('The private IPv4 or IPv6 address within the subnet address range.')
		@minLength(1)
		privateIPAddress: string
	}
}

@description('A private DNS zone configuration in the private endpoint DNS zone group.')
@sealed()
type PrivateDnsZoneConfig = {
	@description('The private DNS zone configuration name.')
	@minLength(1)
	name: string
	@description('The private DNS zone configuration properties.')
	@sealed()
	properties: {
		@description('The ID of the Microsoft.Network/privateDnsZones resource.')
		privateDnsZoneId: string
	}
}

@description('A Microsoft.Network/privateEndpoints/privateDnsZoneGroups resource.')
@sealed()
type PrivateDnsZoneGroupResource = {
	@description('The private DNS zone group name.')
	@minLength(1)
	name: string
	@description('The private DNS zone group properties.')
	@sealed()
	properties: {
		@description('The configurations of existing private DNS zones linked to the private endpoint.')
		@minLength(1)
		@maxLength(5)
		@validate(
			value =>
				sys.length(value) < 2 || (Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						sys.toLower(item.name)
				)) && Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						sys.toLower(sys.last(sys.split(
							item.properties.privateDnsZoneId,
							'/'
						)))
				))),
			'Configuration names must be unique within privateDnsZoneConfigs, ignoring case.\r\nPrivate DNS zone names must be unique within privateDnsZoneConfigs, ignoring case.'
		)
		privateDnsZoneConfigs: PrivateDnsZoneConfig[]
	}
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@description('The authorization settings scoped to the private endpoint.')
	@sealed()
	Authorization: {
		@description('The role assignments scoped to the private endpoint.')
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@description('The diagnostic settings for the Azure-managed network interface.')
	@sealed()
	Insights: {
		@description('The metrics-only diagnostic settings scoped to the Azure-managed network interface.')
		@validate(
			value =>
				sys.empty(value) || sys.empty(sys.filter(
					value,
					item =>
						!sys.empty(item.properties.?logs)
				)),
			'logs must be empty or omitted.'
		)
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The child resources.')
@sealed()
param resources {
	@description('The private DNS zone group. An empty collection leaves DNS integration to the consumer.')
	@maxLength(1)
	privateDnsZoneGroups: PrivateDnsZoneGroupResource[]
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
	@description('The configurable private endpoint properties.')
	@sealed()
	@validate(
		value =>
			value.ipVersionType == 'IPv4' || sys.empty(value.?applicationSecurityGroups),
		'When ipVersionType is "IPv6" or "DualStack", applicationSecurityGroups must be empty.'
	)
	properties: {
		@description('The application security groups to associate with the private endpoint IP configuration.')
		@validate(
			value =>
				value == null || sys.length(value!) < 2 || Common.ContainsUniqueStrings(sys.map(
					value!,
					item =>
						sys.toLower(item.id)
				)),
			'Application security group IDs must be unique within applicationSecurityGroups, ignoring case.'
		)
		applicationSecurityGroups: Common.ReferenceById[]?
		@description('The name assigned to the Azure-managed network interface at creation. It cannot be changed after creation.')
		@minLength(1)
		@maxLength(80)
		customNetworkInterfaceName: string
		@description('The static IP configurations.')
		@minLength(1)
		@validate(
			value =>
				value == null || sys.length(value!) < 2 || (Common.ContainsUniqueStrings(sys.map(
					value!,
					item =>
						sys.toLower(item.name)
				)) && Common.ContainsUniqueStrings(sys.map(
					value!,
					item =>
						sys.toLower(item.properties.privateIPAddress)
				))),
			'IP configuration names must be unique within ipConfigurations, ignoring case.\r\nPrivate IP address strings must be unique within ipConfigurations, ignoring case.'
		)
		ipConfigurations: IPConfiguration[]?
		@description('The IP version type of the private endpoint.')
		ipVersionType:
			| 'DualStack'
			| 'IPv4'
			| 'IPv6'
		@description('The connection submitted for automatic approval using the deployment principal permissions.')
		@minLength(1)
		@maxLength(1)
		privateLinkServiceConnections: AutoApprovePrivateLinkServiceConnection[]
		@description('The existing subnet. Its virtual network must be in the same subscription as the private endpoint.')
		subnet: Common.ReferenceById
	}
	@description('The tags.')
	tags: Common.Tags
}

/* EXISTING RESOURCES */

resource Network_networkInterfaces_ 'Microsoft.Network/networkInterfaces@2026-05-01' existing = {
	name: settings.properties.customNetworkInterfaceName
	dependsOn: [
		Network_privateEndpoints_
	]
}

/* RESOURCES */

resource Network_privateEndpoints_ 'Microsoft.Network/privateEndpoints@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: {
		applicationSecurityGroups: settings.properties.?applicationSecurityGroups
		billingSku: 'PayAsYouGo'
		customNetworkInterfaceName: settings.properties.customNetworkInterfaceName
		ipConfigurations: settings.properties.?ipConfigurations
		ipVersionType: settings.properties.ipVersionType
		privateLinkServiceConnections: settings.properties.privateLinkServiceConnections
		subnet: settings.properties.subnet
	}
	tags: settings.tags
}

resource Network_privateEndpoints_privateDnsZoneGroups_ 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2026-05-01' = [
	for item in resources.privateDnsZoneGroups: {
		name: item.name
		parent: Network_privateEndpoints_
		properties: item.properties
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_privateEndpoints_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_privateEndpoints_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_networkInterfaces_
	}
]
