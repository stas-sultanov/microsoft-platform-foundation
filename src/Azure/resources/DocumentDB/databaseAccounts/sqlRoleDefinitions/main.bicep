metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resource.'

/* SCOPE */

targetScope = 'resourceGroup'

/* TYPES */

@description('The data-plane operations allowed by the role definition.')
@sealed()
type Permission = {
	@description('The allowed data-plane operations.')
	dataActions: string[]
}

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
param parentName resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.name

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
						!(scope == '/' || sys.length(sys.filter(
							sys.split(
								scope,
								'/'
							),
							segment =>
								sys.empty(segment)
						)) == 1 && (sys.length(sys.split(
							scope,
							'/'
						)) == 3 && sys.like(
							scope,
							'/dbs/*'
						) || sys.length(sys.split(
							scope,
							'/'
						)) == 5 && sys.like(
							scope,
							'/dbs/*/colls/*'
						)))
				)),
			'Each scope must be "/", "/dbs/{databaseName}", or "/dbs/{databaseName}/colls/{containerName}".'
		)
		assignableScopes: string[]
		@description('The set of operations allowed through this Role Definition.')
		permissions: Permission[]
		@description('A user-friendly name for the Role Definition. Must be unique for the database account.')
		roleName: string
	}
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // Microsoft.DocumentDB/databaseAccounts requires preview for capacityMode; 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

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
