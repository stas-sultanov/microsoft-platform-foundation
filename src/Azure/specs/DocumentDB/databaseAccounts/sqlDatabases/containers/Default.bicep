metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers resource for a new SQL container.

Decisions:
- Default Provision.
'''

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../../../library/common.bicep'

import * as DocumentDBDatabaseAccounts from '../../../../../library/DocumentDB/databaseAccounts.bicep'

/* TYPES */

@description('A composite index.')
@minLength(2)
type CompositeIndex = CompositeIndexPath[]

@description('A path in a composite index.')
@sealed()
type CompositeIndexPath = {
	@description('The sort order.')
	order:
		| 'ascending'
		| 'descending'
	@description('The property path.')
	path: string
}

@description('A computed property definition.')
@sealed()
type ComputedProperty = {
	@description('The computed property name.')
	name: string
	@description('The query that computes the property value.')
	query: string
}

@description('An excluded indexing path.')
@sealed()
type ExcludedIndexPath = {
	@description('The excluded path.')
	path: string
}

@description('A supported full text language.')
type FullTextLanguage =
	| 'en-US'
	| 'de-DE'
	| 'fr-FR'
	| 'it-IT'
	| 'pt-BR'
	| 'pt-PT'
	| 'es-ES'

@description('A path configured for full text search.')
@sealed()
type FullTextPath = {
	@description('The language of the text at this path.')
	language: FullTextLanguage
	@description('The path to the text field.')
	path: string
}

@description('An included indexing path.')
@sealed()
type IncludedIndexPath = {
	@description('The indexes for this path.')
	indexes: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15'>.properties.resource.indexingPolicy.includedPaths[*].indexes?
	@description('The included path.')
	path: string
}

@description('A spatial index.')
@sealed()
type SpatialIndex = {
	@description('The indexed path.')
	path: string
	@description('The indexed spatial types.')
	@minLength(1)
	types: (
		| 'LineString'
		| 'MultiPolygon'
		| 'Point'
		| 'Polygon')[]
}

@description('A unique key constraint.')
@sealed()
type UniqueKey = {
	@description('The paths forming the unique key.')
	@minLength(1)
	paths: string[]
}

@description('A vector embedding.')
@sealed()
type VectorEmbedding = {
	@description('The vector data type.')
	dataType:
		| 'float16'
		| 'float32'
		| 'int8'
		| 'uint8'
	@description('The number of vector dimensions.')
	@minValue(1)
	@maxValue(4096)
	dimensions: int
	@description('The distance function.')
	distanceFunction:
		| 'cosine'
		| 'dotproduct'
		| 'euclidean'
	@description('The path to the vector field.')
	path: string
}

/* TYPES - Partition Key */

@description('A hash partition key.')
@sealed()
type HashPartitionKey = {
	@description('The partitioning algorithm.')
	kind: 'Hash'
	@description('The partition key path.')
	@minLength(1)
	@maxLength(1)
	paths: string[]
	@description('The partition key definition version.')
	version:
		| 1
		| 2
}

@description('A hierarchical hash partition key.')
@sealed()
type MultiHashPartitionKey = {
	@description('The partitioning algorithm.')
	kind: 'MultiHash'
	@description('The hierarchical partition key paths.')
	@minLength(1)
	@maxLength(3)
	paths: string[]
	@description('The partition key definition version.')
	version: 2
}

@description('A range partition key.')
@sealed()
type RangePartitionKey = {
	@description('The partitioning algorithm.')
	kind: 'Range'
	@description('The partition key path.')
	@minLength(1)
	@maxLength(1)
	paths: string[]
	@description('The partition key definition version.')
	version:
		| 1
		| 2
}

/* TYPES - Resolution Policy */

@description('The custom conflict resolution policy.')
@sealed()
type CustomConflictResolution = {
	@description('The stored procedure for custom conflict resolution.')
	conflictResolutionProcedure: string?
	@description('The conflict resolution mode.')
	mode: 'Custom'
}

@description('The last writer wins conflict resolution policy.')
@sealed()
type LastWriterWinsConflictResolution = {
	@description('The conflict resolution path for last writer wins.')
	conflictResolutionPath: string?
	@description('The conflict resolution mode.')
	mode: 'LastWriterWins'
}

/* TYPES - Vector Index */

@description('A DiskANN vector index.')
@sealed()
type DiskAnnVectorIndex = {
	@description('The candidate list size used when building the index.')
	indexingSearchListSize: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15'>.properties.resource.indexingPolicy.vectorIndexes[*].indexingSearchListSize?
	@description('The path to the vector field.')
	path: string
	@description('The number of bytes used for vector quantization.')
	@maxValue(512)
	@minValue(4)
	quantizationByteSize: int?
	@description('The index type.')
	type: 'diskANN'
	@description('The vector index shard keys.')
	@maxLength(1)
	vectorIndexShardKey: string[]?
}

@description('A flat vector index.')
@sealed()
type FlatVectorIndex = {
	@description('The path to the vector field.')
	path: string
	@description('The index type.')
	type: 'flat'
}

@description('A quantized flat vector index.')
@sealed()
type QuantizedFlatVectorIndex = {
	@description('The path to the vector field.')
	path: string
	@description('The number of bytes used for vector quantization.')
	@maxValue(512)
	quantizationByteSize: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15'>.properties.resource.indexingPolicy.vectorIndexes[*].quantizationByteSize?
	@description('The index type.')
	type: 'quantizedFlat'
	@description('The vector index shard keys.')
	@maxLength(1)
	vectorIndexShardKey: string[]?
}

@description('A vector index.')
@discriminator('type')
type VectorIndex =
	| DiskAnnVectorIndex
	| FlatVectorIndex
	| QuantizedFlatVectorIndex

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
param parentDatabaseAccountName resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.name

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts/sqlDatabases resource.')
param parentSqlDatabaseName string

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
	@validate(
		value =>
			!sys.contains(
				value,
				'/'
			) && !sys.contains(
				value,
				'\\'
			) && !sys.contains(
				value,
				'?'
			) && !sys.contains(
				value,
				'#'
			),
		'name must not contain "/", "\\", "?", or "#".'
	)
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
		@sealed()
		@validate(
			value =>
				(value.?indexingPolicy.indexingMode != 'none' || value.?defaultTtl == null) && sys.empty(sys.filter(
					value.?indexingPolicy.?fullTextIndexes ?? [],
					index =>
						!sys.contains(
							sys.map(
								value.?fullTextPolicy.?fullTextPaths ?? [],
								path =>
									path.path
							),
							index.path
						)
				)) && sys.empty(sys.filter(
					value.?indexingPolicy.?vectorIndexes ?? [],
					index =>
						!sys.contains(
							sys.map(
								value.?vectorEmbeddingPolicy.?vectorEmbeddings ?? [],
								embedding =>
									embedding.path
							),
							index.path
						) || !sys.empty(sys.filter(
							value.?vectorEmbeddingPolicy.?vectorEmbeddings ?? [],
							embedding =>
								embedding.path == index.path && ((index.type == 'flat' && embedding.dimensions > 505) || (index.type != 'flat' && index.?quantizationByteSize != null && index.?quantizationByteSize > embedding.dimensions))
						))
				)),
			'When indexingMode is "none", defaultTtl must not be specified. Each fullTextIndexes path must be present in fullTextPaths. Each vectorIndexes path must be present in vectorEmbeddings. When a vector index type is "flat", the corresponding vectorEmbeddings dimensions must be at most 505. When quantizationByteSize is specified, it must be at most the corresponding vectorEmbeddings dimensions.'
		)
		resource: {
			@description('List of computed properties')
			computedProperties: ComputedProperty[]?
			@description('The conflict resolution policy for the container.')
			@discriminator('mode')
			conflictResolutionPolicy: (
				| CustomConflictResolution
				| LastWriterWinsConflictResolution)?
			@description('The default time to live in seconds.')
			@validate(
				value =>
					value == null
						? true
						: value == -1 || value! > 0,
				'defaultTtl must be -1 or a positive integer.'
			)
			defaultTtl: int?
			@description('The FullText policy for the container.')
			@sealed()
			fullTextPolicy: {
				@description('The default language for full text paths.')
				defaultLanguage: FullTextLanguage
				@description('The full text paths.')
				@minLength(1)
				fullTextPaths: FullTextPath[]
			}?
			@description('The configuration of the indexing policy. By default, the indexing is automatic for all document paths within the container')
			@sealed()
			indexingPolicy: {
				@description('Specifies whether indexing is automatic.')
				automatic: bool
				@description('The composite indexes.')
				compositeIndexes: CompositeIndex[]?
				@description('The excluded paths.')
				excludedPaths: ExcludedIndexPath[]?
				@description('The full text indexes.')
				fullTextIndexes: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15'>.properties.resource.indexingPolicy.fullTextIndexes?
				@description('The included paths.')
				includedPaths: IncludedIndexPath[]?
				@description('The indexing mode.')
				indexingMode:
					| 'consistent'
					| 'none'
				@description('The spatial indexes.')
				spatialIndexes: SpatialIndex[]?
				@description('The vector indexes.')
				vectorIndexes: VectorIndex[]?
			}?
			@description('The configuration of the partition key to be used for partitioning data into multiple partitions')
			@discriminator('kind')
			partitionKey:
				| HashPartitionKey
				| MultiHashPartitionKey
				| RangePartitionKey
			@description('The unique key policy configuration for specifying uniqueness constraints on documents in the collection in the Azure Cosmos DB service.')
			@sealed()
			uniqueKeyPolicy: {
				@description('The unique key constraints.')
				@minLength(1)
				@maxLength(10)
				@validate(
					value =>
						sys.length(sys.flatten(sys.map(
							value,
							item =>
								item.paths
						))) <= 16,
					'The total number of paths in uniqueKeys must be at most 16.'
				)
				uniqueKeys: UniqueKey[]
			}?
			@description('The vector embedding policy for the container.')
			@sealed()
			vectorEmbeddingPolicy: {
				@description('The vector embeddings.')
				@minLength(1)
				vectorEmbeddings: VectorEmbedding[]
			}?
		}
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15'>.tags
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // Microsoft.DocumentDB/databaseAccounts requires preview for capacityMode; 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' existing = {
	name: parentDatabaseAccountName
	resource sqlDatabases_ 'sqlDatabases@2026-03-15' existing = {
		name: parentSqlDatabaseName
	}
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlDatabases_containers_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-03-15' = {
	#disable-next-line BCP036 // Microsoft developers are dummies: Cosmos DB uses a different spelling for the combined identity type.
	identity: settings.identity
	location: settings.location
	name: settings.name
	parent: DocumentDB_databaseAccounts_::sqlDatabases_
	properties: {
		options: settings.properties.?options
		resource: {
			computedProperties: settings.properties.resource.?computedProperties
			conflictResolutionPolicy: settings.properties.resource.?conflictResolutionPolicy
			createMode: 'Default'
			id: settings.name
			indexingPolicy: settings.properties.resource.?indexingPolicy
			partitionKey: settings.properties.resource.partitionKey
			uniqueKeyPolicy: settings.properties.resource.?uniqueKeyPolicy
			// Cosmos DB rejects these properties when sent as null or empty, so they are omitted unless specified.
			...(settings.properties.resource.?defaultTtl != null
				? {
						defaultTtl: settings.properties.resource.?defaultTtl
					}
				: {})
			...(settings.properties.resource.?fullTextPolicy != null
				? {
						fullTextPolicy: settings.properties.resource.?fullTextPolicy
					}
				: {})
			...(settings.properties.resource.?vectorEmbeddingPolicy != null
				? {
						vectorEmbeddingPolicy: settings.properties.resource.?vectorEmbeddingPolicy
					}
				: {})
		}
	}
	tags: settings.tags
}
