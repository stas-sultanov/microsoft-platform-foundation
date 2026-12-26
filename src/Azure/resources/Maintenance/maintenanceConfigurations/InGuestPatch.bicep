metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Maintenance/maintenanceConfigurations resource for scheduled Linux guest patching.

Decisions:
- Use the InGuestPatch scope in user mode.
- Use a four-hour window with a configurable recurrence.
- Install all Linux patch classifications.
- Reboot only when required.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as MaintenanceMaintenanceConfigurations from 'library.bicep'

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The maintenance window of the configuration.')
		@sealed()
		maintenanceWindow: {
			@description('The recurrence interval.')
			recurEvery: string
			@description('The effective start date.')
			startDateTime: string
			@description('The time zone.')
			timeZone: string
		}
		@description('The visibility of the configuration.')
		visibility: MaintenanceMaintenanceConfigurations.Visibility
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Maintenance_maintenanceConfigurations_ 'Microsoft.Maintenance/maintenanceConfigurations@2023-04-01' = {
	location: settings.location
	name: settings.name
	properties: {
		extensionProperties: {
			InGuestPatchMode: 'user'
		}
		installPatches: {
			linuxParameters: {
				classificationsToInclude: [
					'Critical'
					'Other'
					'Security'
				]
			}
			rebootSetting: 'IfRequired'
		}
		maintenanceScope: 'InGuestPatch'
		maintenanceWindow: {
			...settings.properties.maintenanceWindow
			duration: '04:00' // This is the hard requirement on the date of writing this
		}
		visibility: settings.properties.visibility
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Maintenance_maintenanceConfigurations_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Maintenance_maintenanceConfigurations_
	}
]
