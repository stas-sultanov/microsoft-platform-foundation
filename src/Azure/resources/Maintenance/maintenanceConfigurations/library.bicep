metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Defines visibility values for Microsoft.Maintenance/maintenanceConfigurations resources.'
metadata kind = 'Library'

/* TYPES */

@description('The visibility of a maintenance configuration.')
@export()
type Visibility =
	| 'Custom'
	| 'Public'
