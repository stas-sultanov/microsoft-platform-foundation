metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.AppConfiguration/configurationStores resource.

Decisions:
- Use "Pass-through" authentication for the data-plane proxy.
- Require an explicit key-value revision retention period where supported by the SKU.
- Require an explicit purge protection setting where supported by the SKU.
- Require an explicit soft-delete retention period where supported by the SKU.
- Allow telemetry integration with Application Insights.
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
		value.sku.name == 'Standard' || value.sku.name == 'Premium'
			? value.properties.?defaultKeyValueRevisionRetentionPeriodInSeconds != null && value.properties.?enablePurgeProtection != null && value.properties.?softDeleteRetentionInDays != null
			: value.properties.publicNetworkAccess != 'SecuredByPerimeter' && value.properties.?enablePurgeProtection == null && value.properties.?softDeleteRetentionInDays == null && (value.sku.name == 'Free'
					? value.properties.?defaultKeyValueRevisionRetentionPeriodInSeconds == null
					: value.properties.?defaultKeyValueRevisionRetentionPeriodInSeconds != null && value.properties.defaultKeyValueRevisionRetentionPeriodInSeconds! <= 604800),
	'''
When sku.name is "Standard" or "Premium", properties.defaultKeyValueRevisionRetentionPeriodInSeconds, properties.enablePurgeProtection, and properties.softDeleteRetentionInDays must be specified.
When sku.name is "Developer" or "Free", properties.enablePurgeProtection and properties.softDeleteRetentionInDays must not be specified.
When sku.name is "Developer" or "Free", properties.publicNetworkAccess must not be "SecuredByPerimeter".
When sku.name is "Developer", properties.defaultKeyValueRevisionRetentionPeriodInSeconds must be specified and must not exceed 604800.
When sku.name is "Free", properties.defaultKeyValueRevisionRetentionPeriodInSeconds must not be specified.
'''
)
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(5)
	@maxLength(50)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The number of seconds to retain new key-value revisions. An explicit value is required for supported SKUs. The maximum is 604800 for "Developer" and 2592000 for "Standard" and "Premium".\r\nAvailable only when sku.name is "Developer", "Standard", or "Premium".')
		@maxValue(2592000)
		@minValue(3600)
		defaultKeyValueRevisionRetentionPeriodInSeconds: int?
		@description('Specifies whether purge protection is enabled. An explicit value is required for supported SKUs.\r\nAvailable only when sku.name is "Standard" or "Premium".')
		enablePurgeProtection: bool?
		@description('The public network access mode for data-plane traffic. "SecuredByPerimeter" is available only when sku.name is "Standard" or "Premium".')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
		@description('The number of days to retain the soft-deleted store. An explicit value is required for supported SKUs.\r\nAvailable only when sku.name is "Standard" or "Premium".')
		@maxValue(7)
		@minValue(1)
		softDeleteRetentionInDays: int?
		@description('The telemetry configuration.')
		@sealed()
		telemetry: {
			@description('The ID of the Microsoft.Insights/components resource.')
			resourceId: string
		}?
	}
	@description('The SKU.')
	@sealed()
	sku: {
		@description('The name.')
		name:
			| 'Developer'
			| 'Free'
			| 'Premium'
			| 'Standard'
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for properties.telemetry.
resource AppConfiguration_configurationStores_ 'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		dataPlaneProxy: {
			authenticationMode: 'Pass-through'
		}
		defaultKeyValueRevisionRetentionPeriodInSeconds: settings.properties.?defaultKeyValueRevisionRetentionPeriodInSeconds
		disableLocalAuth: true
		enablePurgeProtection: settings.properties.?enablePurgeProtection
		publicNetworkAccess: settings.properties.publicNetworkAccess
		softDeleteRetentionInDays: settings.properties.?softDeleteRetentionInDays
		telemetry: settings.properties.?telemetry
	}
	sku: settings.sku
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		AppConfiguration_configurationStores_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: AppConfiguration_configurationStores_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: AppConfiguration_configurationStores_
	}
]
