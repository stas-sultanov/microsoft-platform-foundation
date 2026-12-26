metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/actionGroups resource for webhook notifications.

Decisions:
- Accept only webhook receivers.
- Require at least one receiver and unique names across the group.
- Allow each receiver to use Microsoft Entra ID or credentials embedded in its URI.
- Treat the action group settings as a secret.
- Allow each receiver to opt into the common alert schema.
- Support a managed identity for network security perimeter integration.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('A webhook receiver.')
@discriminator('type')
type WebhookReceiver =
	| WebhookReceiverAuthEntra
	| WebhookReceiverAuthKey

@description('A webhook receiver authenticated with Microsoft Entra ID.')
@sealed()
type WebhookReceiverAuthEntra = {
	@description('The application identifier URI for Microsoft Entra authentication.')
	identifierUri: string
	@description('The receiver name.')
	name: string
	@description('The object ID of the webhook application.')
	objectId: string
	@description('The webhook URI.')
	serviceUri: string
	@description('The tenant ID for Microsoft Entra authentication.')
	tenantId: string
	@description('The webhook authentication type.')
	type: 'AuthEntra'
	@description('Specifies whether the common alert schema is used.')
	useCommonAlertSchema: bool?
}

@description('A webhook receiver authenticated with credentials in its URI.')
@sealed()
type WebhookReceiverAuthKey = {
	@description('The receiver name.')
	name: string
	@description('The webhook URI, including its authentication credentials.')
	serviceUri: string
	@description('The webhook authentication type.')
	type: 'AuthKey'
	@description('Specifies whether the common alert schema is used.')
	useCommonAlertSchema: bool?
}

/* FUNCTIONS */

@description('Creates a webhook receiver authenticated with Microsoft Entra ID.')
func CreateWebhookReceiverAuthEntra(
	item WebhookReceiverAuthEntra
) resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.webhookReceivers[*] => {
	identifierUri: item.identifierUri
	name: item.name
	objectId: item.objectId
	serviceUri: item.serviceUri
	tenantId: item.tenantId
	useAadAuth: true
	useCommonAlertSchema: item.?useCommonAlertSchema
}

@description('Creates a webhook receiver authenticated with credentials in its URI.')
func CreateWebhookReceiverAuthKey(
	item WebhookReceiverAuthKey
) resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.webhookReceivers[*] => {
	name: item.name
	serviceUri: item.serviceUri
	useAadAuth: false
	useCommonAlertSchema: item.?useCommonAlertSchema
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The resource settings.')
@secure()
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies whether this action group is enabled.')
		enabled: bool
		@description('The short name of the action group.')
		@minLength(1)
		@maxLength(12)
		groupShortName: string
		@description('The webhook receivers.')
		@minLength(1)
		@maxLength(10)
		@validate(
			value =>
				Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						item.name
				)),
			'Webhook receiver names must be unique within webhookReceivers.'
		)
		webhookReceivers: WebhookReceiver[]
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for the action group managed identity used by Foundation for Network Security Perimeter (NSP) integration.
resource Insights_actionGroups_ 'Microsoft.Insights/actionGroups@2024-10-01-preview' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		enabled: settings.properties.enabled
		groupShortName: settings.properties.groupShortName
		webhookReceivers: sys.map(
			settings.properties.webhookReceivers,
			item =>
				item.type == 'AuthEntra'
					? CreateWebhookReceiverAuthEntra(item)
					: CreateWebhookReceiverAuthKey(item)
		)
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_actionGroups_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_actionGroups_
	}
]
