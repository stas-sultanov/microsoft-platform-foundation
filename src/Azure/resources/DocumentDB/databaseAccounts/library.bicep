metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types and functions for Microsoft.DocumentDB/databaseAccounts resources.'
metadata kind = 'Library'

/* TYPES */

@description('The request unit throughput settings.')
@export()
@sealed()
type ThroughputOptions = {
	@description('The autoscale settings.')
	@sealed()
	autoscaleSettings: {
		@description('The maximum throughput the resource can autoscale to.')
		@minValue(1000)
		@validate(
			value =>
				value % 1000 == 0,
			'maxThroughput must be a multiple of 1000.'
		)
		maxThroughput: int
	}?
	@description('Request Units per second.')
	@minValue(400)
	@validate(
		value =>
			value == null
				? true
				: value! % 100 == 0,
		'throughput must be a multiple of 100.'
	)
	throughput: int?
}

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

@description('Determines whether the optional throughput settings select exactly one throughput mode when specified.')
@export()
func IsValidThroughputOptions(
	options ThroughputOptions?
) bool =>
	options == null || ((options.?throughput != null) != (options.?autoscaleSettings != null))
