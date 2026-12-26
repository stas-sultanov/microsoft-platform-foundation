metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/publicIPAddresses resource for a regional Standard v1 public IP address.

Decisions:
- Use the regional Standard v1 SKU with static allocation.
- Allow allocation from an existing public IP prefix.
- Support zonal, zone-redundant, and unspecified placement.
- Require an explicit label reuse scope when configuring DNS.
- Limit reverse DNS and configurable idle timeouts to IPv4.
- Allow Internet routing preference only for IPv4 addresses without single-zone placement.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('The DDoS protection settings for a public IP address.')
@sealed()
type DdosSettings = {
	@description('The DDoS protection custom policy associated with the public IP address.')
	ddosCustomPolicy: Common.ReferenceById?
	@description('The DDoS protection plan associated with the public IP address.')
	ddosProtectionPlan: Common.ReferenceById?
	@description('The DDoS protection mode.')
	protectionMode:
		| 'Disabled'
		| 'Enabled'
		| 'VirtualNetworkInherited'
		| null
}

@description('The configurable properties for a regional public IP address.')
@discriminator('publicIPAddressVersion')
type PublicIPAddressPropertiesInput =
	| PublicIPAddressPropertiesInputIPv4
	| PublicIPAddressPropertiesInputIPv6

@description('The configurable properties for an IPv4 regional public IP address.')
@sealed()
type PublicIPAddressPropertiesInputIPv4 = {
	@description('The DDoS protection custom policy associated with the public IP address.')
	ddosSettings: DdosSettings?
	@description('The optional DNS settings. When supplied, both the domain name label and its reuse scope are required.')
	@sealed()
	dnsSettings: {
		@description('The domain name label used to generate the Azure-managed FQDN.')
		@minLength(1)
		domainNameLabel: string
		@description('The reuse scope for the generated domain name label. Can only be set at creation.')
		domainNameLabelScope: resourceInput<'Microsoft.Network/publicIPAddresses@2026-05-01'>.properties.dnsSettings.domainNameLabelScope
		@description('The reverse FQDN used to create an IPv4 PTR record.')
		reverseFqdn: string?
	}?
	@description('The inbound idle timeout in minutes.')
	@minValue(4)
	@maxValue(30)
	idleTimeoutInMinutes: int?
	@description('The list of tags associated with the public IP address.')
	ipTags: resourceInput<'Microsoft.Network/publicIPAddresses@2026-05-01'>.properties.ipTags?
	@description('The public IP address version.')
	publicIPAddressVersion: 'IPv4'
	@description('The public IP prefix this public IP address should be allocated from.')
	publicIPPrefix: Common.ReferenceById?
}

@description('The configurable properties for an IPv6 regional public IP address.')
@sealed()
type PublicIPAddressPropertiesInputIPv6 = {
	@description('The DDoS protection custom policy associated with the public IP address.')
	ddosSettings: DdosSettings?
	@description('The optional DNS settings. When supplied, both the domain name label and its reuse scope are required.')
	@sealed()
	dnsSettings: {
		@description('The domain name label used to generate the Azure-managed FQDN.')
		@minLength(1)
		domainNameLabel: string
		@description('The reuse scope for the generated domain name label. Can only be set at creation.')
		domainNameLabelScope: resourceInput<'Microsoft.Network/publicIPAddresses@2026-05-01'>.properties.dnsSettings.domainNameLabelScope
	}?
	@description('The list of tags associated with the public IP address. Internet routing preference is not supported for IPv6.')
	@validate(
		value =>
			sys.empty(sys.filter(
				value ?? [],
				tag =>
					tag.?ipTagType == 'RoutingPreference' && tag.?tag == 'Internet'
			)),
		'When Internet routing preference is specified, publicIPAddressVersion must be "IPv4".'
	)
	ipTags: resourceInput<'Microsoft.Network/publicIPAddresses@2026-05-01'>.properties.ipTags?
	@description('The public IP address version.')
	publicIPAddressVersion: 'IPv6'
	@description('The public IP prefix this public IP address should be allocated from.')
	publicIPPrefix: Common.ReferenceById?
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
@validate(
	value =>
		sys.empty(sys.filter(
			value.?properties.?ipTags ?? [],
			tag =>
				tag.?ipTagType == 'RoutingPreference' && tag.?tag == 'Internet'
		)) || sys.length(value.zones) != 1,
	'When Internet routing preference is specified, zones must not contain exactly one entry.'
)
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	properties: PublicIPAddressPropertiesInput?
	@description('The tags.')
	tags: Common.Tags
	@description('The availability zones.')
	zones: Common.ZonesNoneOneAll
}

/* RESOURCES */

resource Network_publicIPAddresses_ 'Microsoft.Network/publicIPAddresses@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: {
		...(settings.?properties ?? {})
		publicIPAllocationMethod: 'Static'
	}
	sku: {
		name: 'Standard'
		tier: 'Regional'
	}
	tags: settings.tags
	zones: settings.zones
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_publicIPAddresses_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_publicIPAddresses_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_publicIPAddresses_
	}
]
