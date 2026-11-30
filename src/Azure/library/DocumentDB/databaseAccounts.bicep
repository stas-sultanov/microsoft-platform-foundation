metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.DocumentDB/databaseAccounts resources.'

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
