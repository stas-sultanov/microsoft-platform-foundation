metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resource.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as DocumentDBDatabaseAccounts from '../library.bicep'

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
						!DocumentDBDatabaseAccounts.IsValidDataPlaneScope(scope)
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

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode; the 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType as read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // 2026-03-15 is the latest stable API with types in the project's Bicep CLI 0.49.2.
resource DocumentDB_databaseAccounts_sqlRoleDefinitions_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions@2026-03-15' = {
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
