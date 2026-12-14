metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Insights/dataCollectionRules resources.'
metadata kind = 'Library'

/* TYPES */

@description('A Log Analytics destination.')
@export()
@sealed()
type LogAnalyticsDestination = {
	@description('The ID of the Microsoft.OperationalInsights/workspaces resource.')
	workspaceResourceId: string
}
