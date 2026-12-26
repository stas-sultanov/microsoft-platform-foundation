metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Maintenance/configurationAssignments resources.'
metadata kind = 'Library'

/* TYPES */

@description('A static maintenance configuration assignment to a specific resource.')
@export()
@sealed()
type StaticResource = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The ID of the Microsoft.Maintenance/maintenanceConfigurations resource.')
		@minLength(1)
		maintenanceConfigurationId: string
	}
}
