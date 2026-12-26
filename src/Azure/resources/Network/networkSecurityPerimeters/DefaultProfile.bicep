metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/networkSecurityPerimeters resource for one profile and its resource associations.

Decisions:
- This spec creates exactly one profile and does not expose a collection of profiles.
- Resource associations can reference only the profile created by this spec.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

import * as NetworkNetworkSecurityPerimetersProfilesAccessRules from 'profiles/accessRules/library.bicep'

import * as NetworkNetworkSecurityPerimetersResourceAssociations from 'resourceAssociations/library.bicep'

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
	profiles: [
		@description('The single profile and its access rules and diagnostic settings.')
		@sealed()
		{
			@description('The extension settings.')
			@sealed()
			extensions: {
				@description('The Azure Monitor extensions.')
				@sealed()
				Insights: {
					@description('The diagnostic settings for the profile.')
					diagnosticSettings: InsightsDiagnosticSettings.Resource[]
				}
			}
			@description('The name.')
			@minLength(1)
			@maxLength(80)
			name: string
			@description('The child resources.')
			@sealed()
			resources: {
				@description('The access rules for the default profile.')
				accessRules: NetworkNetworkSecurityPerimetersProfilesAccessRules.Resource[]
			}
		}
	]
	resourceAssociations: NetworkNetworkSecurityPerimetersResourceAssociations.ResourceInput[]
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
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_networkSecurityPerimeters_ 'Microsoft.Network/networkSecurityPerimeters@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: {}
	tags: settings.tags
}

resource Network_networkSecurityPerimeters_profiles__Default 'Microsoft.Network/networkSecurityPerimeters/profiles@2026-05-01' = {
	name: resources.profiles[0].name
	parent: Network_networkSecurityPerimeters_
	properties: {}
}

resource Network_networkSecurityPerimeters_profiles_accessRules__Default 'Microsoft.Network/networkSecurityPerimeters/profiles/accessRules@2026-05-01' = [
	for item in resources.profiles[0].resources.accessRules: {
		name: item.name
		parent: Network_networkSecurityPerimeters_profiles__Default
		properties: item.properties
	}
]

resource Network_networkSecurityPerimeters_resourceAssociations_ 'Microsoft.Network/networkSecurityPerimeters/resourceAssociations@2026-05-01' = [
	for item in resources.resourceAssociations: {
		name: item.name
		parent: Network_networkSecurityPerimeters_
		properties: {
			...item.properties
			profile: {
				id: Network_networkSecurityPerimeters_profiles__Default.id
			}
		}
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_networkSecurityPerimeters_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_networkSecurityPerimeters_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Network_networkSecurityPerimeters_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_networkSecurityPerimeters_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Network_networkSecurityPerimeters_profiles__Default 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in resources.profiles[0].extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_networkSecurityPerimeters_profiles__Default
	}
]
