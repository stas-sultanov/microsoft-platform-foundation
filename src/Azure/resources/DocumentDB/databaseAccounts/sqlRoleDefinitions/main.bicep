metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resource.

Decisions:
- Define only custom Azure Cosmos DB for NoSQL data-plane roles.
- Derive the role definition GUID from the account resource ID and role name.
- Require at least one assignable scope relative to the account.
- Resolve "/" to the account ID and expand database and container paths beneath it.
- Express permissions as allowlists of data actions.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as DocumentDBDatabaseAccountsSqlRoleDefinitions from 'library.bicep'

/* TYPES */

@description('A supported Azure Cosmos DB for NoSQL data-plane operation or wildcard.')
type DataAction =
	| 'Microsoft.DocumentDB/databaseAccounts/readMetadata'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/*'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/executeQuery'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/executeStoredProcedure'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/*'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/create'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/delete'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/read'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/replace'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/unmask'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/upsert'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/manageConflicts'
	| 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/readChangeFeed'

@description('The data-plane operations allowed by the role definition.')
@sealed()
type Permission = {
	@description('The allowed data-plane operations.')
	dataActions: DataAction[]
}

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
@minLength(3)
@maxLength(44)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('A set of Scopes at or below which Role Assignments may be created using this Role Definition: "/", "/dbs/{databaseName}", or "/dbs/{databaseName}/colls/{containerName}".')
		@minLength(1)
		@validate(
			value =>
				sys.empty(sys.filter(
					value,
					scope =>
						!DocumentDBDatabaseAccountsSqlRoleDefinitions.IsValidDataPlaneScope(scope)
				)),
			'Each scope must be "/", "/dbs/{databaseName}", or "/dbs/{databaseName}/colls/{containerName}".'
		)
		assignableScopes: string[]
		@description('The set of allowed data-plane operations.')
		permissions: Permission[]
		@description('A user-friendly name.')
		roleName: string
	}
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode, which is not available in the 2026-07-15 stable API.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-09-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlRoleDefinitions_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions@2026-07-15' = {
	name: sys.guid(
		DocumentDB_databaseAccounts_.id,
		settings.properties.roleName
	)
	parent: DocumentDB_databaseAccounts_
	properties: {
		assignableScopes: sys.map(
			settings.properties.assignableScopes,
			scope =>
				scope == '/'
					? DocumentDB_databaseAccounts_.id
					: '${DocumentDB_databaseAccounts_.id}${scope}'
		)
		permissions: settings.properties.permissions
		roleName: settings.properties.roleName
		type: 'CustomRole'
	}
}
