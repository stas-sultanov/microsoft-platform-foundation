metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Network/networkSecurityPerimeters/profiles/accessRules resources.'
metadata kind = 'Library'

/* TYPES */

@description('The configuration of a Microsoft.Network/networkSecurityPerimeters/profiles/accessRules resource.')
@export()
@sealed()
type Resource = {
	@description('The resource name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('Properties of the NSP access rule.')
	properties: resourceInput<'Microsoft.Network/networkSecurityPerimeters/profiles/accessRules@2026-05-01'>.properties
}
