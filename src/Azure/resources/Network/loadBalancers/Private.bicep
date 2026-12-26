metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/loadBalancers resource for private load balancing with NIC-based backend pools.

Decisions:
- Use the regional Standard SKU.
- Require at least one private frontend and place all frontends in the same subnet.
- Allow static or dynamic private addresses with independent zone selection per frontend.
- Manage backend pool membership through network interfaces rather than backend IP lists.
- Resolve frontend, backend pool, and probe names within this load balancer.
- Allow inbound NAT rules to target a single port or a port range backed by a pool.
- Support high availability ports for all-protocol load balancing.
- Treat an empty backend pool collection as omitted.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('A NIC-based backend address pool.')
@sealed()
type BackendAddressPoolResource = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The number of seconds the load balancer waits before sending RESET to the client and backend address.')
		@minValue(0)
		drainPeriodInSeconds: int?
	}?
}

@description('The configurable properties of a private frontend IP configuration.')
@discriminator('privateIPAllocationMethod')
type FrontendIPConfigurationProperties =
	| FrontendIPConfigurationPropertiesDynamic
	| FrontendIPConfigurationPropertiesStatic

@description('The configurable properties of a private frontend IP configuration with a dynamically allocated IP address.')
@sealed()
type FrontendIPConfigurationPropertiesDynamic = {
	@description('Specifies whether UDP flow tracking is enabled for traffic associated with the frontend IP configuration.')
	enableConnectionTracking: bool?
	@description('The private IP address version.')
	privateIPAddressVersion:
		| 'IPv4'
		| 'IPv6'
		| null
	@description('The private IP allocation method.')
	privateIPAllocationMethod: 'Dynamic'
	@description('The reference to the Microsoft.Network/virtualNetworks/subnets resource.')
	subnet: Common.ReferenceById
}

@description('The configurable properties of a private frontend IP configuration with a statically allocated IP address.')
@sealed()
type FrontendIPConfigurationPropertiesStatic = {
	@description('Specifies whether UDP flow tracking is enabled for traffic associated with the frontend IP configuration.')
	enableConnectionTracking: bool?
	@description('The private IP address.')
	@minLength(1)
	privateIPAddress: string
	@description('The private IP address version.')
	privateIPAddressVersion:
		| 'IPv4'
		| 'IPv6'
		| null
	@description('The private IP allocation method.')
	privateIPAllocationMethod: 'Static'
	@description('The reference to the Microsoft.Network/virtualNetworks/subnets resource.')
	subnet: Common.ReferenceById
}

@description('The private frontend IP configuration.')
@sealed()
type FrontendIPConfigurationResource = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	properties: FrontendIPConfigurationProperties
	@description('The availability zones.')
	zones: Common.ZonesNoneOneAll
}

@description('The inbound NAT rule.')
@sealed()
type InboundNatRuleResourceInput = {
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.?frontendPort == null
				? value.?frontendPortRangeStart != null && value.?frontendPortRangeEnd != null && value.?backendAddressPool != null && value.frontendPortRangeStart! <= value.frontendPortRangeEnd!
				: value.?frontendPortRangeStart == null && value.?frontendPortRangeEnd == null && value.?backendAddressPool == null,
		'When frontendPort is specified, frontendPortRangeStart, frontendPortRangeEnd, and backendAddressPool must not be specified.\r\nWhen frontendPort is not specified, frontendPortRangeStart, frontendPortRangeEnd, and backendAddressPool must be specified.\r\nWhen frontendPortRangeStart and frontendPortRangeEnd are specified, frontendPortRangeStart must be less than or equal to frontendPortRangeEnd.'
	)
	properties: {
		@description('The reference by name to the backend address pool of this load balancer.')
		backendAddressPool: ReferenceByName?
		@description('The port used for the internal endpoint.')
		@maxValue(65535)
		@minValue(1)
		backendPort: int
		@description('Specifies whether floating IP is enabled. Can only be set at creation.')
		enableFloatingIP: bool?
		@description('Specifies whether bidirectional TCP reset is enabled on TCP flow idle timeout or unexpected connection termination. Applies only when the protocol is TCP.')
		enableTcpReset: bool?
		@description('The reference by name to the frontend IP configuration of this load balancer.')
		frontendIPConfiguration: ReferenceByName
		@description('The frontend port of a single-port rule.')
		@maxValue(65534)
		@minValue(1)
		frontendPort: int?
		@description('The end of the frontend port range of a backend address pool rule.')
		@maxValue(65534)
		@minValue(1)
		frontendPortRangeEnd: int?
		@description('The start of the frontend port range of a backend address pool rule.')
		@maxValue(65534)
		@minValue(1)
		frontendPortRangeStart: int?
		@description('The TCP idle timeout in minutes. Applies only when the protocol is TCP.')
		@maxValue(30)
		@minValue(4)
		idleTimeoutInMinutes: int?
		@description('The transport protocol.')
		protocol:
			| 'All'
			| 'Tcp'
			| 'Udp'
	}
}

@description('The load balancing rule.')
@sealed()
type LoadBalancingRuleResourceInput = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.protocol == 'All'
				? value.frontendPort == 0 && value.backendPort == 0
				: value.frontendPort != 0 && value.backendPort != 0,
		'When protocol is "All", frontendPort and backendPort must be 0.\r\nWhen protocol is not "All", frontendPort and backendPort must not be 0.'
	)
	properties: {
		@description('The reference by name to the backend address pool of this load balancer.')
		backendAddressPool: ReferenceByName
		@description('The backend port. Value 0 enables high availability ports.')
		@maxValue(65535)
		@minValue(0)
		backendPort: int
		@description('Specifies whether floating IP is enabled. Can only be set at creation.')
		enableFloatingIP: bool?
		@description('Specifies whether bidirectional TCP reset is enabled on TCP flow idle timeout or unexpected connection termination. Applies only when the protocol is TCP.')
		enableTcpReset: bool?
		@description('The reference by name to the frontend IP configuration of this load balancer.')
		frontendIPConfiguration: ReferenceByName
		@description('The frontend port. Value 0 enables high availability ports.')
		@maxValue(65534)
		@minValue(0)
		frontendPort: int
		@description('The TCP idle timeout in minutes. Applies only when the protocol is TCP.')
		@maxValue(30)
		@minValue(4)
		idleTimeoutInMinutes: int?
		@description('The load distribution policy.')
		loadDistribution:
			| 'Default'
			| 'SourceIP'
			| 'SourceIPProtocol'
			| null
		@description('The reference by name to the probe of this load balancer.')
		probe: ReferenceByName?
		@description('The transport protocol. Value "All" with ports 0 enables high availability ports.')
		protocol:
			| 'All'
			| 'Tcp'
			| 'Udp'
	}
}

@description('The health probe.')
@sealed()
type ProbeResource = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			(value.protocol == 'Tcp') == (value.?requestPath == null),
		'When protocol is "Http" or "Https", requestPath must be specified.\r\nWhen protocol is "Tcp", requestPath must not be specified.'
	)
	properties: {
		@description('The probe interval in seconds.')
		@minValue(5)
		intervalInSeconds: int?
		@description('The handling of new connections when all backend instances are probed down.')
		noHealthyBackendsBehavior:
			| 'AllProbedDown'
			| 'AllProbedUp'
			| null
		@description('The probe port.')
		@maxValue(65535)
		@minValue(1)
		port: int
		@description('The number of consecutive successful or failed probes required to change the endpoint state.')
		@minValue(1)
		probeThreshold: int?
		@description('The probe protocol.')
		protocol:
			| 'Http'
			| 'Https'
			| 'Tcp'
		@description('The URI used for requesting health status.')
		@minLength(1)
		requestPath: string?
	}
}

/* TYPES - REFERENCE */

@description('A resource reference within the current deployment scope.')
@sealed()
type ReferenceByName = {
	@description('The resource name.')
	name: string
}

/* FUNCTIONS */

@description('Creates a reference to a child resource of a load balancer.')
func CreateChildReference(
	resourceType string,
	loadBalancerName string,
	childName string
) Common.ReferenceById => {
	id: az.resourceId(
		resourceType,
		loadBalancerName,
		childName
	)
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The NIC-based backend address pools.')
		backendAddressPools: BackendAddressPoolResource[]?
		@description('The private frontend IP configurations. All entries must reference the same subnet.')
		@minLength(1)
		@validate(
			value =>
				sys.length(sys.union(
					sys.map(
						value,
						item =>
							sys.toLower(item.properties.subnet.id)
					),
					[]
				)) == 1,
			'frontendIPConfigurations must reference the same subnet.'
		)
		frontendIPConfigurations: FrontendIPConfigurationResource[]
		@description('The inbound NAT rules.')
		inboundNatRules: InboundNatRuleResourceInput[]?
		@description('The load balancing rules.')
		loadBalancingRules: LoadBalancingRuleResourceInput[]?
		@description('The health probes.')
		probes: ProbeResource[]?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_loadBalancers_ 'Microsoft.Network/loadBalancers@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: {
		backendAddressPools: sys.empty(settings.properties.?backendAddressPools ?? [])
			? null
			: settings.properties.?backendAddressPools
		frontendIPConfigurations: sys.map(
			settings.properties.frontendIPConfigurations,
			item =>
				sys.empty(item.zones)
					? {
							name: item.name
							properties: item.properties
						}
					: {
							name: item.name
							properties: item.properties
							zones: item.zones
						}
		)
		inboundNatRules: settings.properties.?inboundNatRules == null
			? null
			: sys.map(
					settings.properties.inboundNatRules!,
					item =>
						({
							name: item.name
							properties: {
								backendAddressPool: item.properties.?backendAddressPool == null
									? null
									: CreateChildReference(
											'Microsoft.Network/loadBalancers/backendAddressPools',
											settings.name,
											item.properties.backendAddressPool!.name
										)
								backendPort: item.properties.backendPort
								enableFloatingIP: item.properties.?enableFloatingIP
								enableTcpReset: item.properties.?enableTcpReset
								frontendIPConfiguration: CreateChildReference(
									'Microsoft.Network/loadBalancers/frontendIPConfigurations',
									settings.name,
									item.properties.frontendIPConfiguration.name
								)
								frontendPort: item.properties.?frontendPort
								frontendPortRangeEnd: item.properties.?frontendPortRangeEnd
								frontendPortRangeStart: item.properties.?frontendPortRangeStart
								idleTimeoutInMinutes: item.properties.?idleTimeoutInMinutes
								protocol: item.properties.protocol
							}
						})
				)
		loadBalancingRules: settings.properties.?loadBalancingRules == null
			? null
			: sys.map(
					settings.properties.loadBalancingRules!,
					item =>
						({
							name: item.name
							properties: {
								backendAddressPool: CreateChildReference(
									'Microsoft.Network/loadBalancers/backendAddressPools',
									settings.name,
									item.properties.backendAddressPool.name
								)
								backendPort: item.properties.backendPort
								enableFloatingIP: item.properties.?enableFloatingIP
								enableTcpReset: item.properties.?enableTcpReset
								frontendIPConfiguration: CreateChildReference(
									'Microsoft.Network/loadBalancers/frontendIPConfigurations',
									settings.name,
									item.properties.frontendIPConfiguration.name
								)
								frontendPort: item.properties.frontendPort
								idleTimeoutInMinutes: item.properties.?idleTimeoutInMinutes
								loadDistribution: item.properties.?loadDistribution
								probe: item.properties.?probe == null
									? null
									: CreateChildReference(
											'Microsoft.Network/loadBalancers/probes',
											settings.name,
											item.properties.probe!.name
										)
								protocol: item.properties.protocol
							}
						})
				)
		probes: settings.properties.?probes
		scope: 'Private'
	}
	sku: {
		name: 'Standard'
		tier: 'Regional'
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_loadBalancers_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_loadBalancers_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_loadBalancers_
	}
]
