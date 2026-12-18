metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts/sqlDatabases resource for point-in-time recovery of a deleted SQL database.

Decisions:
- Restore Provision.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
@minLength(3)
@maxLength(44)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	@minLength(1)
	@maxLength(255)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The database restore settings.')
		@sealed()
		resource: {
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
	}
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode; the 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType as read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // 2026-03-15 is the latest stable API with types in the project's Bicep CLI 0.49.2.
resource DocumentDB_databaseAccounts_sqlDatabases_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-03-15' = {
	name: settings.name
	parent: DocumentDB_databaseAccounts_
	properties: {
		resource: {
			createMode: 'Restore'
			id: settings.name
			restoreParameters: settings.properties.resource.restoreParameters
		}
	}
}
