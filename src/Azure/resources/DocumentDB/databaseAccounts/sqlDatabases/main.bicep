metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.DocumentDB/databaseAccounts/sqlDatabases resource.'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../../library/common.bicep'

import * as DocumentDBDatabaseAccounts from '../../../../library/DocumentDB/databaseAccounts.bicep'

/* TYPES */

@description('The settings for creating a new SQL database.')
@sealed()
type DefaultDatabaseResource = {
	@description('The creation mode.')
	createMode: 'Default'
}

@description('The settings for restoring a SQL database.')
@sealed()
type RestoreDatabaseResource = {
	@description('The creation mode.')
	createMode: 'Restore'
	@description('The parameters for restoring the database.')
	@sealed()
	restoreParameters: {
		@description('The ID of the Microsoft.DocumentDB/locations/restorableDatabaseAccounts resource.')
		restoreSource: string
		@description('The restore point in UTC, in ISO 8601 format.')
		restoreTimestampInUtc: string
		@description('Specifies whether time to live is disabled after the restore.')
		restoreWithTtlDisabled: bool?
	}
}

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
param parentName resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.name

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(255)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The throughput settings.')
		@validate(
			value =>
				value == null || ((value.?throughput != null) != (value.?autoscaleSettings != null)),
			'When options is specified, exactly one of throughput or autoscaleSettings must be specified.'
		)
		options: DocumentDBDatabaseAccounts.ThroughputOptions?
		@description('The database creation settings.')
		@discriminator('createMode')
		resource:
			| DefaultDatabaseResource
			| RestoreDatabaseResource
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-03-15'>.tags
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // Microsoft.DocumentDB/databaseAccounts requires preview for capacityMode; 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlDatabases_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-03-15' = {
	#disable-next-line BCP036 // Cosmos DB's Bicep type omits the space in the combined managed identity type.
	identity: settings.identity
	location: settings.location
	name: settings.name
	parent: DocumentDB_databaseAccounts_
	properties: {
		options: settings.properties.?options
		resource: sys.union(
			settings.properties.resource,
			{
				id: settings.name
			}
		)
	}
	tags: settings.tags
}
