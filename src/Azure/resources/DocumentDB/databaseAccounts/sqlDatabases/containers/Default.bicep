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
- Use the "Default" create mode.
- Use the container name as its data-plane ID.
- Allow dedicated container throughput with either manual provisioning or autoscale, but not both.
- Require an explicit partition key version and restrict hierarchical keys to version 2.
- Allow computed properties with unique, non-reserved names.
- Support unique keys spanning multiple paths.
- Allow an optional stored procedure for custom conflict resolution.
- Allow a custom comparison path for last-writer-wins conflict resolution.
- Keep automatic indexing of all paths unless an indexing policy is specified.
- Require the root path to appear exactly once across included and excluded paths for consistent indexing.
- Support composite and spatial indexes under consistent indexing.
- Reject a default time to live when indexing is disabled.
- Require a default language and a language per path for full-text search.
- Require each full-text index to match a declared full-text path.
- Require each vector index to match an embedding by path and support its dimensions.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../../library.bicep'

import * as DocumentDBDatabaseAccountsSqlDatabases from '../library.bicep'

/* TYPES */

@description('A composite index.')
@minLength(2)
@maxLength(8)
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
	@validate(
		value =>
			!sys.contains(
				[
					'id'
					'_attachments'
					'_etag'
					'_rid'
					'_self'
					'_ts'
				],
				value
			),
		'name must not be "id", "_attachments", "_etag", "_rid", "_self", or "_ts".'
	)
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
	indexes: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-07-15'>.properties.resource.indexingPolicy.includedPaths[*].indexes?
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

/* TYPES - INDEXING POLICY */

@description('The container indexing policy.')
@discriminator('indexingMode')
type IndexingPolicy =
	| IndexingPolicyConsistent
	| IndexingPolicyNone

@description('A consistent indexing policy with the root path included or excluded exactly once.')
@sealed()
type IndexingPolicyConsistent = {
	@description('Specifies whether indexing is automatic.')
	automatic: bool
	@description('The composite indexes.')
	compositeIndexes: CompositeIndex[]?
	@description('The excluded paths.')
	@maxLength(1500)
	excludedPaths: ExcludedIndexPath[]?
	@description('The full text indexes.')
	fullTextIndexes: resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-07-15'>.properties.resource.indexingPolicy.fullTextIndexes?
	@description('The included paths.')
	@maxLength(1500)
	includedPaths: IncludedIndexPath[]?
	@description('The indexing mode.')
	indexingMode: 'consistent'
	@description('The spatial indexes.')
	spatialIndexes: SpatialIndex[]?
	@description('The vector indexes.')
	vectorIndexes: VectorIndex[]?
}

@description('A policy that disables indexing.')
@sealed()
type IndexingPolicyNone = {
	@description('Specifies whether indexing is automatic.')
	automatic: false
	@description('The indexing mode.')
	indexingMode: 'none'
}

/* TYPES - PARTITION KEY */

@description('The container partition key.')
@discriminator('kind')
type PartitionKey =
	| PartitionKeyHash
	| PartitionKeyMultiHash
	| PartitionKeyRange

@description('A hash partition key.')
@sealed()
type PartitionKeyHash = {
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
type PartitionKeyMultiHash = {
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
type PartitionKeyRange = {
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

/* TYPES - RESOLUTION POLICY */

@description('The container conflict resolution policy.')
@discriminator('mode')
type ConflictResolutionPolicy =
	| ConflictResolutionPolicyCustom
	| ConflictResolutionPolicyLastWriterWins

@description('The custom conflict resolution policy.')
@sealed()
type ConflictResolutionPolicyCustom = {
	@description('The stored procedure for custom conflict resolution.')
	conflictResolutionProcedure: string?
	@description('The conflict resolution mode.')
	mode: 'Custom'
}

@description('The last writer wins conflict resolution policy.')
@sealed()
type ConflictResolutionPolicyLastWriterWins = {
	@description('The conflict resolution path for last writer wins.')
	conflictResolutionPath: string?
	@description('The conflict resolution mode.')
	mode: 'LastWriterWins'
}

/* TYPES - VECTOR INDEX */

@description('A vector index.')
@discriminator('type')
type VectorIndex =
	| VectorIndexDiskANN
	| VectorIndexFlat
	| VectorIndexQuantizedFlat

@description('A DiskANN vector index.')
@sealed()
type VectorIndexDiskANN = {
	@description('The candidate list size used when building the index.')
	@minValue(25)
	@maxValue(500)
	indexingSearchListSize: int?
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
type VectorIndexFlat = {
	@description('The path to the vector field.')
	path: string
	@description('The index type.')
	type: 'flat'
}

@description('A quantized flat vector index.')
@sealed()
type VectorIndexQuantizedFlat = {
	@description('The path to the vector field.')
	path: string
	@description('The number of bytes used for vector quantization.')
	@maxValue(512)
	@minValue(4)
	quantizationByteSize: int?
	@description('The index type.')
	type: 'quantizedFlat'
	@description('The vector index shard keys.')
	@maxLength(1)
	vectorIndexShardKey: string[]?
}

/* FUNCTIONS */

@description('Checks that the root path occurs exactly once across included and excluded paths.')
func HasSingleRootPath(
	policy IndexingPolicyConsistent
) bool =>
	sys.length(sys.filter(
		sys.concat(
			policy.?includedPaths ?? [],
			policy.?excludedPaths ?? []
		),
		item =>
			item.path == '/*'
	)) == 1

@description('Checks the full text and vector indexes against the corresponding paths and embeddings.')
func IsValidIndexConfiguration(
	policy IndexingPolicyConsistent,
	fullTextPaths FullTextPath[],
	embeddings VectorEmbedding[]
) bool =>
	sys.empty(sys.filter(
		policy.?fullTextIndexes ?? [],
		index =>
			!sys.contains(
				sys.map(
					fullTextPaths,
					path =>
						path.path
				),
				index.path
			)
	)) && sys.empty(sys.filter(
		policy.?vectorIndexes ?? [],
		index =>
			!IsValidVectorIndex(
				index,
				embeddings
			)
	))

@description('Checks that a vector index has a matching embedding and respects its dimensions.')
func IsValidVectorIndex(
	index resourceInput<'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-07-15'>.properties.resource.indexingPolicy.vectorIndexes[*],
	embeddings VectorEmbedding[]
) bool =>
	sys.contains(
		sys.map(
			embeddings,
			embedding =>
				embedding.path
		),
		index.path
	) && sys.empty(sys.filter(
		embeddings,
		embedding =>
			embedding.path == index.path && (index.type == 'flat'
				? embedding.dimensions > 505
				: (index.?quantizationByteSize ?? 0) > embedding.dimensions)
	))

/* PARAMETERS */

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts resource.')
@minLength(3)
@maxLength(44)
param parentDatabaseAccountName string

@description('The name of the parent Microsoft.DocumentDB/databaseAccounts/sqlDatabases resource.')
@minLength(1)
@maxLength(255)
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
		@sealed()
		@validate(
			value =>
				value.?indexingPolicy.indexingMode == 'consistent'
					? IsValidIndexConfiguration(
							value.indexingPolicy!,
							value.?fullTextPolicy.?fullTextPaths ?? [],
							value.?vectorEmbeddingPolicy.?vectorEmbeddings ?? []
						)
					: value.?indexingPolicy.indexingMode != 'none' || value.?defaultTtl == null,
			'''
When indexingMode is "none", defaultTtl must not be specified.
Each fullTextIndexes path must be present in fullTextPaths.
Each vectorIndexes path must be present in vectorEmbeddings.
When a vector index type is "flat", the corresponding vectorEmbeddings dimensions must be at most 505.
When quantizationByteSize is specified, it must be at most the corresponding vectorEmbeddings dimensions.
'''
		)
		resource: {
			@description('The computed properties.')
			@maxLength(20)
			@validate(
				value =>
					Common.ContainsUniqueStrings(sys.map(
						value ?? [],
						item =>
							item.name
					)),
				'Computed property names must be unique within computedProperties.'
			)
			computedProperties: ComputedProperty[]?
			@description('The conflict resolution policy for the container.')
			conflictResolutionPolicy: ConflictResolutionPolicy?
			@description('The default time to live in seconds.')
			@maxValue(2147483647)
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
			@description('The indexing policy. When omitted, all document paths are indexed automatically.')
			@validate(
				value =>
					value.?indexingMode == 'consistent'
						? HasSingleRootPath(value!)
						: true,
				'When indexingMode is "consistent", the root path "/*" must appear exactly once across includedPaths and excludedPaths.'
			)
			indexingPolicy: IndexingPolicy?
			@description('The partition key used to distribute data across partitions.')
			partitionKey: PartitionKey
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
	tags: Common.Tags
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode, which is not available in the 2026-07-15 stable API.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-09-01-preview' existing = {
	name: parentDatabaseAccountName
	resource sqlDatabases_ 'sqlDatabases@2026-07-15' existing = {
		name: parentSqlDatabaseName
	}
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_sqlDatabases_containers_ 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2026-07-15' = {
	#disable-next-line BCP036 // Cosmos DB's Bicep type omits the space in the combined managed identity type.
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
