metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Cache/redisEnterprise resource.

Decisions:
- Support only Azure Managed Redis SKUs.
- Provision the cluster without its database.
- Require an explicit high availability setting.
- Require a maintenance configuration even when no custom weekly windows are specified.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('Cluster-level maintenance configuration.')
@sealed()
type MaintenanceConfiguration = {
	@description('The custom maintenance windows. When specified and nonempty, at least two windows totaling at least 18 hours per week are required.')
	@validate(
		value =>
			sys.empty(value ?? []) || (sys.length(value!) >= 2 && sys.reduce(
				value!,
				0,
				(
					total,
					window
				) =>
					total + sys.dateTimeToEpoch(sys.dateTimeAdd(
						'1970-01-01T00:00:00Z',
						window.duration
					))
			) >= 64800),
		'''
When maintenanceWindows is not empty, maintenanceWindows must contain at least 2 windows and the total duration of maintenanceWindows must be at least 18 hours.
'''
	)
	maintenanceWindows: MaintenanceWindow[]?
}

@description('A weekly maintenance window.')
@sealed()
type MaintenanceWindow = {
	@description('The duration in ISO 8601 format.')
	@validate(
		value =>
			sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) >= 14400,
		'duration must be at least 4 hours.'
	)
	duration: string
	@description('The recurring schedule.')
	@sealed()
	schedule: {
		@description('The day of the week.')
		dayOfWeek:
			| 'Friday'
			| 'Monday'
			| 'Saturday'
			| 'Sunday'
			| 'Thursday'
			| 'Tuesday'
			| 'Wednesday'
	}
	@description('The start hour in UTC.')
	@maxValue(23)
	@minValue(0)
	startHourUtc: int
	@description('The maintenance window type.')
	type: 'Weekly'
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
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(60)
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies dataset replication.')
		highAvailability: Common.DisabledEnabledState
		@description('Cluster-level maintenance configuration.')
		maintenanceConfiguration: MaintenanceConfiguration
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccessWithoutPerimeter
	}
	@description('The SKU.')
	@sealed()
	sku: {
		@description('The name.')
		name:
			| 'Balanced_B0'
			| 'Balanced_B1'
			| 'Balanced_B3'
			| 'Balanced_B5'
			| 'Balanced_B10'
			| 'Balanced_B20'
			| 'Balanced_B50'
			| 'Balanced_B100'
			| 'Balanced_B150'
			| 'Balanced_B250'
			| 'Balanced_B350'
			| 'Balanced_B500'
			| 'Balanced_B700'
			| 'Balanced_B1000'
			| 'ComputeOptimized_X3'
			| 'ComputeOptimized_X5'
			| 'ComputeOptimized_X10'
			| 'ComputeOptimized_X20'
			| 'ComputeOptimized_X50'
			| 'ComputeOptimized_X100'
			| 'ComputeOptimized_X150'
			| 'ComputeOptimized_X250'
			| 'ComputeOptimized_X350'
			| 'ComputeOptimized_X500'
			| 'ComputeOptimized_X700'
			| 'FlashOptimized_A250'
			| 'FlashOptimized_A500'
			| 'FlashOptimized_A700'
			| 'FlashOptimized_A1000'
			| 'FlashOptimized_A1500'
			| 'FlashOptimized_A2000'
			| 'FlashOptimized_A4500'
			| 'MemoryOptimized_M10'
			| 'MemoryOptimized_M20'
			| 'MemoryOptimized_M50'
			| 'MemoryOptimized_M100'
			| 'MemoryOptimized_M150'
			| 'MemoryOptimized_M250'
			| 'MemoryOptimized_M350'
			| 'MemoryOptimized_M500'
			| 'MemoryOptimized_M700'
			| 'MemoryOptimized_M1000'
			| 'MemoryOptimized_M1500'
			| 'MemoryOptimized_M2000'
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Cache_redisEnterprise_ 'Microsoft.Cache/redisEnterprise@2026-09-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		...settings.properties
		minimumTlsVersion: '1.2'
	}
	sku: settings.sku
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Cache_redisEnterprise_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Cache_redisEnterprise_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Cache_redisEnterprise_
	}
]
