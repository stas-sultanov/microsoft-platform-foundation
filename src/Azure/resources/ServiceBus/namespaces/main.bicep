metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ServiceBus/namespaces resource.

Decisions:
- Manage messaging entities separately from the namespace.
- Require an explicit IP address family selection for namespace endpoints.
- Require explicit capacity and partition count only for Premium namespaces.
- Distribute Premium messaging units evenly across partitions with at most 16 units per partition.
- Allow optional geo-data replication for Premium namespaces.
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
@validate(
	value =>
		value.sku.name == 'Premium'
			? value.sku.?capacity != null && value.properties.?premiumMessagingPartitions != null && (value.sku.?capacity ?? 0) % (value.properties.?premiumMessagingPartitions ?? 1) == 0 && (value.sku.?capacity ?? 0) <= (value.properties.?premiumMessagingPartitions ?? 1) * 16
			: value.sku.?capacity == null && value.properties.?geoDataReplication == null && value.properties.?premiumMessagingPartitions == null,
	'''
When sku.name is "Premium", sku.capacity and properties.premiumMessagingPartitions must be specified, sku.capacity must be divisible by properties.premiumMessagingPartitions, and sku.capacity must not exceed 16 times properties.premiumMessagingPartitions.
When sku.name is not "Premium", sku.capacity, properties.geoDataReplication, and properties.premiumMessagingPartitions must not be specified.
'''
)
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(6)
	@maxLength(50)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Alternate name specified when alias and namespace names are same.')
		alternateName: string?
		@description('Geo-data replication settings for the namespace.\r\nAvailable only when settings.sku.name is "Premium".')
		geoDataReplication: resourceInput<'Microsoft.ServiceBus/namespaces@2026-01-01'>.properties.geoDataReplication?
		@description('IP address type for namespace endpoints.')
		ipAddressType:
			| 'DualStack'
			| 'IPv4'
		@description('The number of premium messaging partitions for the namespace.\r\nAvailable only when settings.sku.name is "Premium".')
		premiumMessagingPartitions:
			| 1
			| 2
			| 4
			| null
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
	}
	@description('The SKU.')
	@sealed()
	sku: {
		@description('The messaging units for the namespace.\r\nAvailable only when settings.sku.name is "Premium".')
		capacity:
			| 1
			| 2
			| 4
			| 8
			| 16
			| 32
			| 64
			| null
		@description('The name.')
		name:
			| 'Basic'
			| 'Premium'
			| 'Standard'
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource ServiceBus_namespaces_ 'Microsoft.ServiceBus/namespaces@2026-01-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		...settings.properties
		disableLocalAuth: true
		minimumTlsVersion: '1.3'
	}
	sku: settings.sku
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		ServiceBus_namespaces_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: ServiceBus_namespaces_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: ServiceBus_namespaces_
	}
]
