metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.AppConfiguration/configurationStores resource with extensions.'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../library/Authorization/roleAssignments.bicep'

import * as Common from '../../../library/common.bicep'

import * as InsightsDiagnosticSettings from '../../../library/Insights/diagnosticSettings.bicep'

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
		(value.sku.name == 'Premium' || value.sku.name == 'Standard') || (value.properties.?enablePurgeProtection == null && value.properties.?softDeleteRetentionInDays == null),
	'When sku.name is neither "Premium" nor "Standard", properties.enablePurgeProtection and properties.softDeleteRetentionInDays must not be specified.'
)
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	name: resourceInput<'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview'>.name
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies whether purge protection is enabled.\r\nAvailable only when sku.name is "Standard" or "Premium".')
		enablePurgeProtection: bool?
		@description('The network access mode.')
		publicNetworkAccess:
			| 'Disabled'
			| 'Enabled'
			| 'SecuredByPerimeter'
		@description('The amount of days that the resource will be retained when it is soft deleted.\r\nAvailable only when sku.name is "Standard" or "Premium".')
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
	tags: resourceInput<'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview'>.tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // properties.telemetry is available only in the preview API.
resource AppConfiguration_configurationStores_ 'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		dataPlaneProxy: {
			authenticationMode: 'Pass-through'
		}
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

#disable-next-line use-recent-api-versions // logAnalyticsDestinationType is available only in the preview API.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: AppConfiguration_configurationStores_
	}
]
