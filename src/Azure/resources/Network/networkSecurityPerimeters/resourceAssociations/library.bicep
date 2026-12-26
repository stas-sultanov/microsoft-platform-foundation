metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Network/networkSecurityPerimeters/resourceAssociations resources.'
metadata kind = 'Library'

/* IMPORTS */

import * as Common from '../../../library.bicep'

/* TYPES */

@description('The resource association settings when the module supplies the profile.')
@export()
@sealed()
type ResourceInput = {
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The access mode of the resource association.')
		accessMode:
			| 'Audit'
			| 'Enforced'
			| 'Learning'
		@description('The reference to the PaaS resource to be associated.')
		privateLinkResource: Common.ReferenceById
	}
}
