metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Storage/storageAccounts resource for standard-tier Blob storage.

Decisions:
- Use a Standard StorageV2 account.
- Provision only the default Blob service and manage containers separately.
- Require HTTPS for all requests.
- Default to OAuth for data access.
- Disable NFSv3 and SFTP even when hierarchical namespaces are enabled.
- Require an explicit DNS endpoint type.
- Allow dual-stack endpoint and routing preferences.
- Support version-level immutability and geo-priority replication.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRuleAssociations from '../../Insights/dataCollectionRuleAssociations/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('The network access rules for a storage account.')
@sealed()
type NetworkAcls = {
	@description('The traffic allowed to bypass network rules. Use None to disable bypass.')
	@validate(
		value =>
			value == 'None' || sys.empty(sys.filter(
				sys.split(
					value,
					','
				),
				item =>
					!sys.contains(
						[
							'AzureServices'
							'Logging'
							'Metrics'
						],
						sys.trim(item)
					)
			)),
		'bypass must be "None" or a comma-separated list of "AzureServices", "Logging", or "Metrics".'
	)
	bypass: string
	@description('The action for traffic that matches no network rule.')
	defaultAction:
		| 'Allow'
		| 'Deny'
	@description('The IPv4 network rules.')
	ipRules: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.networkAcls.ipRules?
	@description('The IPv6 network rules.')
	ipv6Rules: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.networkAcls.ipv6Rules?
	@description('The resource instance access rules.')
	resourceAccessRules: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.networkAcls.resourceAccessRules?
	@description('The virtual network rules.')
	virtualNetworkRules: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.networkAcls.virtualNetworkRules?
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
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The child resources.')
@sealed()
param resources {
	blobServices: [
		@description('The default Blob service and its diagnostic settings.')
		@sealed()
		{
			@description('The extension settings.')
			@sealed()
			extensions: {
				@description('The Azure Monitor extensions.')
				@sealed()
				Insights: {
					@description('The diagnostic settings for the Blob service.')
					diagnosticSettings: InsightsDiagnosticSettings.Resource[]
				}
			}
			@description('The name.')
			name: 'default'
		}
	]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(24)
	@minLength(3)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The access tier for the storage account.')
		accessTier:
			| 'Cold'
			| 'Cool'
			| 'Hot'
			| 'Smart'
			| null
		@description('Specifies whether cross-tenant object replication is allowed.')
		allowCrossTenantReplication: bool
		@description('The allowed scope for copying data between storage accounts.')
		allowedCopyScope:
			| 'AAD'
			| 'All'
			| 'PrivateLink'
		@description('The type of endpoint.')
		dnsEndpointType:
			| 'AzureDnsZone'
			| 'Standard'
		@description('The dual-stack endpoint settings.')
		dualStackEndpointPreference: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.dualStackEndpointPreference?
		@description('The geo-priority replication settings.')
		geoPriorityReplicationStatus: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.geoPriorityReplicationStatus?
		@description('The version-level immutability settings for the storage account.')
		immutableStorageWithVersioning: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.immutableStorageWithVersioning?
		@description('Specifies whether hierarchical namespace (HNS) is enabled.')
		isHnsEnabled: bool?
		@description('The network access control list for the storage account.')
		networkAcls: NetworkAcls
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
		@description('The network routing preference for data transfers.')
		routingPreference: resourceInput<'Microsoft.Storage/storageAccounts@2026-09-01'>.properties.routingPreference?
	}
	@description('The SKU.')
	@sealed()
	sku: {
		name:
			| 'Standard_LRS'
			| 'Standard_GRS'
			| 'Standard_RAGRS'
			| 'Standard_ZRS'
			| 'Standard_GZRS'
			| 'Standard_RAGZRS'
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Storage_storageAccounts_ 'Microsoft.Storage/storageAccounts@2026-09-01' = {
	identity: settings.identity
	kind: 'StorageV2'
	location: settings.location
	name: settings.name
	properties: {
		...settings.properties
		allowBlobPublicAccess: false
		allowSharedKeyAccess: false
		defaultToOAuthAuthentication: true
		isLocalUserEnabled: false
		isNfsV3Enabled: false
		isSftpEnabled: false
		minimumTlsVersion: 'TLS1_2'
		networkAcls: settings.properties.networkAcls
		supportsHttpsTrafficOnly: true
	}
	sku: settings.sku
	tags: settings.tags
	resource blobServices_ 'blobServices' = {
		name: resources.blobServices[0].name
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Storage_storageAccounts_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_
	}
]

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.Insights.dataCollectionRuleAssociations: {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Storage_storageAccounts_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Storage_storageAccounts__blobServices_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in resources.blobServices[0].extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Storage_storageAccounts_::blobServices_
	}
]
