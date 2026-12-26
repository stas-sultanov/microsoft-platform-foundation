metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/networkSecurityPerimeters/profiles resource.

Decisions:
- Allow access rules to be provisioned with the profile.
- Manage resource associations separately at the perimeter level.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as InsightsDiagnosticSettings from '../../../Insights/diagnosticSettings/library.bicep'

import * as NetworkNetworkSecurityPerimetersProfilesAccessRules from 'accessRules/library.bicep'

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The name of the parent Microsoft.Network/networkSecurityPerimeters resource.')
@minLength(1)
@maxLength(80)
param parentName string

@description('The child resources.')
@sealed()
param resources {
	accessRules: NetworkNetworkSecurityPerimetersProfilesAccessRules.Resource[]
}?

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
}

/* EXISTING RESOURCES */

resource Network_networkSecurityPerimeters_ 'Microsoft.Network/networkSecurityPerimeters@2026-05-01' existing = {
	name: parentName
}

/* RESOURCES */

resource Network_networkSecurityPerimeters_profiles_ 'Microsoft.Network/networkSecurityPerimeters/profiles@2026-05-01' = {
	name: settings.name
	parent: Network_networkSecurityPerimeters_
	properties: {}
}

resource Network_networkSecurityPerimeters_profiles_accessRules_ 'Microsoft.Network/networkSecurityPerimeters/profiles/accessRules@2026-05-01' = [
	for item in resources.?accessRules ?? []: {
		name: item.name
		parent: Network_networkSecurityPerimeters_profiles_
		properties: item.properties
	}
]

/* EXTENSIONS */

#disable-next-line use-recent-api-versions // The preview version is required for consistency with other diagnostic settings using logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_networkSecurityPerimeters_profiles_
	}
]
