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
- Default Provision.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

import * as DocumentDBDatabaseAccounts from '../library.bicep'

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
				DocumentDBDatabaseAccounts.IsValidThroughputOptions(value),
			'When options is specified, exactly one of throughput or autoscaleSettings must be specified.'
		)
		options: DocumentDBDatabaseAccounts.ThroughputOptions?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode; the 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType as read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // 2026-03-15 is the latest stable API with types in the project's Bicep CLI 0.49.2.
resource DocumentDB_databaseAccounts_sqlDatabases_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-03-15' = {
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
