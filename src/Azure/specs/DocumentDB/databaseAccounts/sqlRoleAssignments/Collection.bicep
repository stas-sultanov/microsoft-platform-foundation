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

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as DocumentDBDatabaseAccounts from '../../../../library/DocumentDB/databaseAccounts.bicep'

/* TYPES */

@description('A Cosmos DB SQL role assignment.')
@sealed()
type SqlRoleAssignmentResourceInput = {
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The principal id.')
		principalId: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2026-03-15'>.properties.principalId
		@description('The name of the Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resource.')
		roleDefinitionName: string
		@description('The data-plane scope: "/" for the account, "/dbs/{databaseName}" for a database, or "/dbs/{databaseName}/colls/{containerName}" for a container.')
		@validate(
			value =>
				DocumentDBDatabaseAccounts.IsValidDataPlaneScope(value),
			'scope must be "/", "/dbs/{databaseName}", or "/dbs/{databaseName}/colls/{containerName}".'
		)
		scope: string
	}
}

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
param parentName resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.name

@description('Collection of role assignments.')
@sealed()
param resources {
	sqlRoleAssignments: SqlRoleAssignmentResourceInput[]
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // Microsoft.DocumentDB/databaseAccounts requires preview for capacityMode; 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

resource DocumentDB_databaseAccounts_sqlRoleDefinitions_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions@2026-03-15' existing = [
	for item in resources.sqlRoleAssignments: {
		name: item.properties.roleDefinitionName
		parent: DocumentDB_databaseAccounts_
	}
]

/* RESOURCES */

@batchSize(1)
resource DocumentDB_databaseAccounts_sqlRoleAssignments_ 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2026-03-15' = [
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
