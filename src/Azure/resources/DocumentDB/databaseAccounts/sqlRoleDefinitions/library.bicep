metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable functions for Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions resources.'
metadata kind = 'Library'

/* FUNCTIONS */

@description('Determines whether a relative Cosmos DB data-plane scope is valid.')
@export()
func IsValidDataPlaneScope(
	scope string
) bool =>
	scope == '/' || IsValidDataPlaneScopeSegments(sys.split(
		scope,
		'/'
	))

@description('Determines whether the segments form a database or container scope.')
func IsValidDataPlaneScopeSegments(
	segments string[]
) bool =>
	segments[?0] == '' && segments[?1] == 'dbs' && !sys.empty(segments[?2] ?? '') && (sys.length(segments) == 3 || sys.length(segments) == 5 && segments[?3] == 'colls' && !sys.empty(segments[?4] ?? ''))
