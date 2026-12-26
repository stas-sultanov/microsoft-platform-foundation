metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts/sqlDatabases resource for a new SQL database.

Decisions:
- Use the "Default" create mode.
- Use the database name as its data-plane ID.
- Allow shared database throughput with either manual provisioning or autoscale, but not both.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

import * as DocumentDBDatabaseAccountsSqlDatabases from 'library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
@minLength(3)
@maxLength(44)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(255)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The throughput settings.')
		@validate(
			value =>
				DocumentDBDatabaseAccountsSqlDatabases.IsValidThroughputOptions(value),
			'When options is specified, exactly one of throughput or autoscaleSettings must be specified.'
		)
		options: DocumentDBDatabaseAccountsSqlDatabases.ThroughputOptions?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode, which is not available in the 2026-07-15 stable API.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-09-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlDatabases_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-07-15' = {
	#disable-next-line BCP036 // Cosmos DB's Bicep type omits the space in the combined managed identity type.
	identity: settings.identity
	location: settings.location
	name: settings.name
	parent: DocumentDB_databaseAccounts_
	properties: {
		options: settings.properties.?options
		resource: {
			createMode: 'Default'
			id: settings.name
		}
	}
	tags: settings.tags
}
