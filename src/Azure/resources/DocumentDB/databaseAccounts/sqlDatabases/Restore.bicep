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
- Use the "Restore" create mode.
- Use the database name as its data-plane ID.
- Require the restorable account resource ID and a UTC restore point.
- Allow the restore to disable time to live (TTL).
- Restore without overriding location, identity, tags, or throughput.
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

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode, which is not available in the 2026-07-15 stable API.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-09-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlDatabases_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2026-07-15' = {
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
