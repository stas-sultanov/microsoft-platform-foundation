metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/publicIPPrefixes resource for regional Standard v1 static IP address allocation with extensions.

Decisions:
- Regional Standard SKU and static prefix allocation are fixed for this spec.
- Prefix length and public IP prefix properties are consumer-configured through the module parameters.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('The configurable properties for a regional public IP prefix.')
@discriminator('publicIPAddressVersion')
type PublicIPPrefixPropertiesInput =
	| PublicIPPrefixPropertiesIPv4
	| PublicIPPrefixPropertiesIPv6

@description('The configurable properties for an IPv4 regional public IP prefix.')
@sealed()
type PublicIPPrefixPropertiesIPv4 = {
	@description('The list of tags associated with the public IP prefix.')
	ipTags: resourceInput<'Microsoft.Network/publicIPPrefixes@2026-03-01'>.properties.ipTags?
	@description('The CIDR prefix length.')
	@minValue(28)
	@maxValue(31)
	prefixLength: int
	@description('The public IP address version.')
	publicIPAddressVersion: 'IPv4'
}

@description('The configurable properties for an IPv6 regional public IP prefix.')
@sealed()
type PublicIPPrefixPropertiesIPv6 = {
	@description('The list of tags associated with the public IP prefix.')
	@validate(
		value =>
			sys.empty(sys.filter(
				value ?? [],
				tag =>
					tag.?ipTagType == 'RoutingPreference' && tag.?tag == 'Internet'
			)),
		'When Internet routing preference is specified, publicIPAddressVersion must be "IPv4".'
	)
	ipTags: resourceInput<'Microsoft.Network/publicIPPrefixes@2026-03-01'>.properties.ipTags?
	@description('The CIDR prefix length.')
	@minValue(124)
	@maxValue(127)
	prefixLength: int
	@description('The public IP address version.')
	publicIPAddressVersion: 'IPv6'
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
	properties: PublicIPPrefixPropertiesInput
	@description('The tags.')
	tags: Common.Tags
	@description('A list of availability zones denoting the IP allocated for the resource needs to come from.')
	zones:
		| [
			'1'
		]
		| [
			'2'
		]
		| [
			'3'
		]
		| [
			'1'
			'2'
			'3'
		]
		| null
}

/* RESOURCES */

resource Network_publicIPPrefixes_ 'Microsoft.Network/publicIPPrefixes@2026-03-01' = {
	location: settings.location
	name: settings.name
	properties: settings.properties
	sku: {
		name: 'Standard'
		tier: 'Regional'
	}
	tags: settings.tags
	zones: settings.?zones
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_publicIPPrefixes_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_publicIPPrefixes_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_publicIPPrefixes_
	}
]
