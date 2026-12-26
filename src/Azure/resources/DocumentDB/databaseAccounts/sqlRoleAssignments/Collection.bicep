metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments resources for Cosmos DB data-plane access.

Decisions:
- Derives assignment names from the account, scope, principal, and role definition.
- Deploys role assignments sequentially.
'''
metadata kind = 'ResourceChildCollection'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as DocumentDBDatabaseAccountsSqlRoleDefinitions from '../sqlRoleDefinitions/library.bicep'

/* TYPES */

@description('A Cosmos DB SQL role assignment.')
@sealed()
type ResourceInput = {
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The principal id.')
		principalId: string
		@description('The name of the Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resource.')
		roleDefinitionName: string
		@description('The data-plane scope: "/" for the account, "/dbs/{databaseName}" for a database, or "/dbs/{databaseName}/colls/{containerName}" for a container.')
		@validate(
			value =>
				DocumentDBDatabaseAccountsSqlRoleDefinitions.IsValidDataPlaneScope(value),
			'scope must be "/", "/dbs/{databaseName}", or "/dbs/{databaseName}/colls/{containerName}".'
		)
		scope: string
	}
}

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
@minLength(3)
@maxLength(44)
param parentName string

@description('Collection of role assignments.')
@sealed()
param resources {
	@maxLength(800)
	sqlRoleAssignments: ResourceInput[]
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode, which is not available in the 2026-07-15 stable API.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-09-01-preview' existing = {
	name: parentName
}

resource DocumentDB_databaseAccounts_sqlRoleDefinitions_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions@2026-07-15' existing = [
	for item in resources.sqlRoleAssignments: {
		name: item.properties.roleDefinitionName
		parent: DocumentDB_databaseAccounts_
	}
]

/* RESOURCES */

@batchSize(1)
resource DocumentDB_databaseAccounts_sqlRoleAssignments_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2026-07-15' = [
	for (item, index) in resources.sqlRoleAssignments: {
		name: sys.guid(
			DocumentDB_databaseAccounts_.id,
			item.properties.scope,
			item.properties.principalId,
			item.properties.roleDefinitionName
		)
		parent: DocumentDB_databaseAccounts_
		properties: {
			principalId: item.properties.principalId
			roleDefinitionId: DocumentDB_databaseAccounts_sqlRoleDefinitions_[index].id
			scope: '${DocumentDB_databaseAccounts_.id}${item.properties.scope}'
		}
	}
]
