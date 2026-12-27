metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/dataCollectionRules resource for Change Tracking and Inventory on Linux VMs.

Decisions:
- Use the ChangeTracking-Linux extension.
- Scan "/etc/.*.conf" recursively with sudo every 15 minutes and follow symbolic links.
- Collect service and software changes every 5 minutes.
- Collect inventory every 10 hours.
- Route both configuration change streams and the configuration data stream to one Log Analytics workspace.
- Retry deployment on "InvalidOutputTable".
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRules from 'library.bicep'

import * as InsightsDiagnosticSettings from '../diagnosticSettings/library.bicep'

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
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The specification of destinations.')
		@sealed()
		destinations: {
			@description('Log Analytics destinations.')
			logAnalytics: [
				InsightsDataCollectionRules.LogAnalyticsDestination
			]
		}
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

// The output tables may not be ready when this rule is deployed.
@retryOn([
	'InvalidOutputTable'
])
resource Insights_dataCollectionRules_ 'Microsoft.Insights/dataCollectionRules@2024-03-11' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		dataFlows: [
			{
				destinations: [
					'Default'
				]
				streams: [
					'Microsoft-ConfigurationChange'
					'Microsoft-ConfigurationChangeV2'
					'Microsoft-ConfigurationData'
				]
			}
		]
		dataSources: {
			extensions: [
				{
					extensionName: 'ChangeTracking-Linux'
					extensionSettings: {
						enableFiles: true
						enableInventory: true
						enableRegistry: false
						enableServices: true
						enableSoftware: true
						fileSettings: {
							fileCollectionFrequency: 900
							fileInfo: [
								{
									destinationPath: '/etc/.*.conf'
									enabled: true
									groupTag: 'Recommended'
									links: 'Follow'
									maxContentsReturnable: 5000000
									maxOutputSize: 500000
									name: 'ChangeTrackingLinuxPath_default'
									pathType: 'File'
									recurse: true
									type: 'File'
									useSudo: true
								}
							]
						}
						inventorySettings: {
							inventoryCollectionFrequency: 36000
						}
						servicesSettings: {
							serviceCollectionFrequency: 300
						}
						softwareSettings: {
							softwareCollectionFrequency: 300
						}
					}
					name: 'CTDataSource-Linux'
					streams: [
						'Microsoft-ConfigurationChange'
						'Microsoft-ConfigurationChangeV2'
						'Microsoft-ConfigurationData'
					]
				}
			]
		}
		description: 'Data collection rule for Linux virtual machine Change Tracking and Inventory.'
		destinations: {
			logAnalytics: [
				{
					...settings.properties.destinations.logAnalytics[0]
					name: 'Default'
				}
			]
		}
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_dataCollectionRules_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_dataCollectionRules_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Insights_dataCollectionRules_
	}
]
