metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Insights/dataCollectionRuleAssociations resources.'
metadata kind = 'Library'

/* TYPES */

@description('DataCollectionRuleAssociation resource configuration.')
@export()
@sealed()
type Resource = {
	@description('The name.')
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11'>.properties
}
