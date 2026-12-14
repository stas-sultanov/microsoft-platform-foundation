metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Network/networkSecurityPerimeters resources.'
metadata kind = 'Library'

/* IMPORTS */

import * as Common from '../../library.bicep'

/* TYPES */

@description('The configuration of a Microsoft.Network/networkSecurityPerimeters/profiles/accessRules resource.')
@export()
@sealed()
type AccessRuleResource = {
	@description('The resource name.')
	name: string
	@description('Properties of the NSP access rule.')
	properties: resourceInput<'Microsoft.Network/networkSecurityPerimeters/profiles/accessRules@2026-03-01'>.properties
}

@description('The configuration of a Microsoft.Network/networkSecurityPerimeters/resourceAssociations resource.')
@export()
@sealed()
type ResourceAssociationResource = {
	@description('The resource name.')
	name: string
	@description('Properties of the NSP resource association.')
	properties: resourceInput<'Microsoft.Network/networkSecurityPerimeters/resourceAssociations@2026-03-01'>.properties
}

@description('The configuration of a Microsoft.Network/networkSecurityPerimeters/resourceAssociations resource.')
@export()
@sealed()
type ResourceAssociationResourceInput = {
	@description('The name.')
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
