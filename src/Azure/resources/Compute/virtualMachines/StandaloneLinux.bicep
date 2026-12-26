metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/virtualMachines resource for a security-hardened standalone Linux virtual machine with an existing managed OS disk and consumer-selected extensions.

Decisions:
- Uses regular priority without an availability set or virtual machine scale set.
- Attaches existing disks and network interfaces, detaching them when the VM is deleted. The first network interface is primary.
- The consumer verifies that the OS disk has Linux, the Azure VM agent, disabled password authentication, and compatibility with Trusted Launch and the VM size.
- Configures patching without provisioning a local account or SSH key.
- When enabling the Metadata Security Protocol (MSP), the consumer selects the IMDS and WireServer modes, verifies OS and regional support, and registers Microsoft.Compute/ProxyAgentPreview. MSP is incompatible with Azure Backup.
- The consumer must install the Linux Guest Proxy Agent before enabling MSP. The platform does not install it automatically.
- Uses customer-scheduled InGuestPatch maintenance and reboots only when required.
- Installs only the extensions listed in resources.extensions, in array order. The consumer must include AADSSHLoginForLinux for Entra SSH access, AzureMonitorLinuxAgent for monitoring, and GuestAttestation for boot integrity monitoring.
- Guest Attestation requires outbound access to Azure Attestation.
- Azure Monitor Agent data collection requires a data collection rule.
- The consumer must use no caching for data disks larger than 4095 GiB.
- The consumer verifies that the selected size supports the OS disk architecture and controller, the number of disks and NICs, and the deployment region and zone.
- The consumer grants the VM identities access to any extension downloads and Key Vault certificate secrets before the extensions run.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as ComputeVirtualMachinesExtensions from 'extensions/library.bicep'

import * as InsightsDataCollectionRuleAssociations from '../../Insights/dataCollectionRuleAssociations/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

import * as MaintenanceConfigurationAssignments from '../../Maintenance/configurationAssignments/library.bicep'

/* TYPES */

@description('An existing managed data disk to attach to the virtual machine and retain when the virtual machine is deleted.')
@sealed()
type DataDisk = {
	@description('The disk caching mode.')
	caching: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.storageProfile.dataDisks[*].caching
	@description('The logical unit number. It must be unique within the virtual machine.')
	@minValue(0)
	@maxValue(63)
	lun: int
	@description('The managed data disk to attach.')
	managedDisk: Common.ReferenceById
}

@description('The MSP configuration for a host endpoint.')
@sealed()
type HostEndpointSettings = {
	@description('The enforcement mode for this endpoint.')
	mode:
		| 'Audit'
		| 'Disabled'
		| 'Enforce'
}

@description('An existing bootable managed Linux OS disk with the Azure VM agent, created separately from an image. The VM deployment does not provision a local user or SSH key.')
@sealed()
type OsDisk = {
	@description('The disk caching mode.')
	caching: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.storageProfile.osDisk.caching
	@description('The managed OS disk to attach.')
	managedDisk: Common.ReferenceById
}

/* FUNCTIONS */

@description('Checks for the extension types required by this Linux VM specification.')
func HasRequiredExtensions(
	types string[]
) bool =>
	sys.contains(
		types,
		'AADSSHLoginForLinux'
	) && sys.contains(
		types,
		'AzureMonitorLinuxAgent'
	) && sys.contains(
		types,
		'GuestAttestation'
	)

/* PARAMETERS */

@description('VM-scoped Azure resources. Requires a customer-scheduled InGuestPatch maintenance assignment.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
	@description('The required customer-scheduled guest patch configuration.')
	@sealed()
	Maintenance: {
		@description('At least one scheduled InGuestPatch assignment.')
		@minLength(1)
		@validate(
			value =>
				sys.length(sys.filter(
					value,
					item =>
						sys.empty(item.properties.?maintenanceConfigurationId)
				)) == 0,
			'Each assignment must reference a maintenance configuration.'
		)
		configurationAssignments: MaintenanceConfigurationAssignments.Resource[]
	}
}

@description('The child resources.')
@sealed()
param resources {
	@description('The Linux extensions.\r\nProvisioned sequentially.')
	@validate(
		value =>
			Common.ContainsUniqueStrings(sys.map(
				value,
				item =>
					item.name
			)) && HasRequiredExtensions(sys.map(
				value,
				item =>
					item.properties.type
			)),
		'extensions.name must be unique within the VM.\r\nextensions must include AADSSHLoginForLinux, AzureMonitorLinuxAgent, and GuestAttestation.'
	)
	extensions: ComputeVirtualMachinesExtensions.Resource[]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	@discriminator('type')
	identity:
		| Common.IdentitySystemAndUserAssigned
		| Common.IdentitySystemAssigned
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(64)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The gallery applications that should be made available to the VM.')
		applicationProfile: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.applicationProfile?
		@description('The existing capacity reservation group.')
		@sealed()
		capacityReservation: {
			@description('The reference to the Microsoft.Compute/capacityReservationGroups resource.')
			capacityReservationGroup: Common.ReferenceById
		}?
		@description('The hardware settings.')
		@sealed()
		hardwareProfile: {
			@description('The virtual machine size.')
			@minLength(1)
			vmSize: string
		}
		@description('The network settings.')
		@sealed()
		networkProfile: {
			@description('One or more existing NICs, retained when the VM is deleted.\r\nThe first NIC is primary; network configuration is owned by the consumer.')
			@minLength(1)
			networkInterfaces: Common.ReferenceById[]
		}
		@description('The VM security settings.')
		@sealed()
		securityProfile: {
			@description('The Metadata Security Protocol settings.')
			@sealed()
			@validate(
				value =>
					value.enabled == (value.?imds != null) && value.enabled == (value.?wireServer != null),
				'When enabled is true, imds and wireServer must be specified.\r\nWhen enabled is false, imds and wireServer must not be specified.'
			)
			proxyAgentSettings: {
				@description('Whether to enable MSP. The consumer must install the Guest Proxy Agent beforehand.')
				enabled: bool
				@description('The Instance Metadata Service settings.')
				imds: HostEndpointSettings?
				@description('The WireServer settings.')
				wireServer: HostEndpointSettings?
			}
		}
		@description('The storage settings.')
		@sealed()
		storageProfile: {
			@description('The existing managed data disks to attach. Logical unit numbers must be unique.')
			@maxLength(64)
			@validate(
				value =>
					Common.ContainsUniqueIntegers(sys.map(
						value ?? [],
						item =>
							item.lun
					)),
				'Data disk logical unit numbers must be unique.'
			)
			dataDisks: DataDisk[]?
			@description('The existing bootable managed Linux OS disk with the Azure VM agent.')
			osDisk: OsDisk
		}
	}
	@description('The tags.')
	tags: Common.Tags
	@description('The availability zone.')
	zones: Common.ZonesNoneOne
}

/* RESOURCES */

resource Compute_virtualMachines_ 'Microsoft.Compute/virtualMachines@2026-04-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		applicationProfile: settings.properties.?applicationProfile
		capacityReservation: settings.properties.?capacityReservation
		diagnosticsProfile: {
			bootDiagnostics: {
				enabled: true
			}
		}
		hardwareProfile: settings.properties.hardwareProfile
		networkProfile: {
			networkInterfaces: [
				for (item, index) in settings.properties.networkProfile.networkInterfaces: {
					id: settings.properties.networkProfile.networkInterfaces[index].id
					properties: {
						deleteOption: 'Detach'
						primary: index == 0
					}
				}
			]
		}
		osProfile: {
			linuxConfiguration: {
				patchSettings: {
					assessmentMode: 'AutomaticByPlatform'
					automaticByPlatformSettings: {
						bypassPlatformSafetyChecksOnUserSchedule: true
						rebootSetting: 'IfRequired'
					}
					patchMode: 'AutomaticByPlatform'
				}
			}
		}
		priority: 'Regular'
		securityProfile: {
			proxyAgentSettings: {
				...settings.properties.securityProfile.proxyAgentSettings
				addProxyAgentExtension: false
			}
			securityType: 'TrustedLaunch'
			uefiSettings: {
				secureBootEnabled: true
				vTpmEnabled: true
			}
		}
		storageProfile: {
			dataDisks: [
				for item in settings.properties.storageProfile.?dataDisks ?? []: {
					caching: item.caching
					createOption: 'Attach'
					deleteOption: 'Detach'
					lun: item.lun
					managedDisk: item.managedDisk
				}
			]
			osDisk: {
				caching: settings.properties.storageProfile.osDisk.caching
				createOption: 'Attach'
				deleteOption: 'Detach'
				managedDisk: settings.properties.storageProfile.osDisk.managedDisk
				osType: 'Linux'
			}
		}
	}
	tags: settings.tags
	zones: settings.zones
}

@batchSize(1)
resource Compute_virtualMachines_extensions_ 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = [
	for item in resources.extensions: {
		location: settings.location
		name: item.name
		parent: Compute_virtualMachines_
		properties: item.properties
		tags: settings.tags
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_virtualMachines_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.Insights.dataCollectionRuleAssociations: {
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]

resource Maintenance_configurationAssignments_ 'Microsoft.Maintenance/configurationAssignments@2023-04-01' = [
	for item in extensions.?Maintenance.configurationAssignments ?? []: {
		location: settings.location
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]
