metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.OperationalInsights/workspaces/tables resource for custom log ingestion.

Decisions:
- Use the table name as the schema name.
- Require display names and descriptions for the table and every column.
- Require exactly one "TimeGenerated" column of type "dateTime".
- Enforce unique column names, ignoring case only for the Auxiliary plan.
- Allow an explicit analytics retention period only for the Analytics plan.
- Inherit workspace retention when analytics retention is omitted on the Analytics plan.
- Default total retention to the analytics retention period.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../../library.bicep'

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

/* PARAMETERS */

@description('The extension settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The name of the parent Microsoft.OperationalInsights/workspaces resource.')
@minLength(4)
@maxLength(63)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The custom log table name, including the "_CL" suffix.')
	@minLength(4)
	@maxLength(63)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			(value.plan == 'Analytics'
				? value.?retentionInDays == null || value.?totalRetentionInDays == null || value.totalRetentionInDays! >= value.retentionInDays!
				: value.?retentionInDays == null) && Common.ContainsUniqueStrings(sys.map(
				value.schema.columns,
				column =>
					value.plan == 'Auxiliary'
						? sys.toLower(column.name)
						: column.name
			)),
		'''
When plan is "Basic" or "Auxiliary", retentionInDays must not be specified.
When plan is "Analytics" and both retentionInDays and totalRetentionInDays are specified, totalRetentionInDays must be at least retentionInDays.
Column names must be unique within the table, ignoring case for the "Auxiliary" plan.
'''
	)
	properties: {
		@description('The plan.')
		plan:
			| 'Analytics'
			| 'Auxiliary'
			| 'Basic'
		@description('The data access protection level.')
		protectionLevel:
			| 'General'
			| 'Protected'
		@description('The analytics retention in days. When omitted or null, the table inherits the workspace retention.\r\nAvailable only when plan is "Analytics".')
		@minValue(4)
		@maxValue(730)
		retentionInDays: int?
		@description('The custom log table schema, including "TimeGenerated" of type "dateTime".')
		@validate(
			value =>
				sys.length(sys.filter(
					value.columns,
					column =>
						column.name == 'TimeGenerated' && column.type == 'dateTime'
				)) == 1,
			'columns must contain exactly one column named "TimeGenerated" of type "dateTime".'
		)
		schema: TableSchema
		@description('The total retention in days. When omitted or null, the table uses the analytics retention without additional long-term retention.')
		@minValue(4)
		@maxValue(4383)
		totalRetentionInDays: int?
	}
}

/* EXISTING RESOURCES */

resource OperationalInsights_workspaces_ 'Microsoft.OperationalInsights/workspaces@2026-03-01' existing = {
	name: parentName
}

/* RESOURCES */

resource OperationalInsights_workspaces_tables_ 'Microsoft.OperationalInsights/workspaces/tables@2026-03-01' = {
	name: settings.name
	parent: OperationalInsights_workspaces_
	properties: {
		plan: settings.properties.plan
		protectionLevel: settings.properties.protectionLevel
		#disable-next-line BCP328 // The API supports -1 for Analytics to inherit workspace retention despite the schema minimum of 4.
		retentionInDays: settings.properties.plan == 'Analytics'
			? settings.properties.?retentionInDays ?? -1
			: null
		schema: {
			...settings.properties.schema
			name: settings.name
		}
		#disable-next-line BCP328 // The API supports -1 to inherit retentionInDays despite the schema minimum of 4.
		totalRetentionInDays: settings.properties.?totalRetentionInDays ?? -1
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		OperationalInsights_workspaces_tables_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: OperationalInsights_workspaces_tables_
	}
]
