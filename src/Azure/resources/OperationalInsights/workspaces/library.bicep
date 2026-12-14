metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.OperationalInsights/workspaces resources.'
metadata kind = 'Library'

/* TYPES */

@description('A table column.')
@sealed()
type TableColumn = {
	@description('The logical data type hint.')
	dataTypeHint:
		| 'armPath'
		| 'guid'
		| 'ip'
		| 'uri'
		| 'vector16'
		| null
	@description('The description.')
	description: string
	@description('The display name.')
	displayName: string
	@description('The name.')
	@minLength(2)
	@maxLength(45)
	name: string
	@description('The data type.')
	type:
		| 'boolean'
		| 'dateTime'
		| 'dynamic'
		| 'guid'
		| 'int'
		| 'long'
		| 'real'
		| 'string'
}

@description('The table schema.')
@export()
@sealed()
type TableSchema = {
	@description('The table columns.')
	@minLength(1)
	@maxLength(500)
	columns: TableColumn[]
	@description('The table description.')
	description: string
	@description('The table display name.')
	displayName: string
}
