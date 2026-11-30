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
- Supports Microsoft Entra ID authentication and credentials supplied in the webhook URI.
'''

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../library/Authorization/roleAssignments.bicep'

import * as Common from '../../../library/common.bicep'

/* TYPES */

@description('A webhook receiver authenticated with Microsoft Entra ID.')
@sealed()
type EntraAuthWebhookReceiver = {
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
	type: 'EntraAuth'
	@description('Specifies whether the common alert schema is used.')
	useCommonAlertSchema: bool?
}

@description('A webhook receiver authenticated with credentials in its URI.')
@sealed()
type KeyAuthWebhookReceiver = {
	@description('The receiver name.')
	name: string
	@description('The webhook URI, including its authentication credentials.')
	serviceUri: string
	@description('The webhook authentication type.')
	type: 'KeyAuth'
	@description('Specifies whether the common alert schema is used.')
	useCommonAlertSchema: bool?
}

@description('A webhook receiver.')
@discriminator('type')
type WebhookReceiver =
	| EntraAuthWebhookReceiver
	| KeyAuthWebhookReceiver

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
		groupShortName: resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.groupShortName
		@description('The webhook receivers.')
		@minLength(1)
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
	tags: resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // Action group managed identity is available only in the preview API.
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
				item.type == 'EntraAuth'
					? {
							identifierUri: item.identifierUri
							name: item.name
							objectId: item.objectId
							serviceUri: item.serviceUri
							tenantId: item.tenantId
							useAadAuth: true
							useCommonAlertSchema: item.?useCommonAlertSchema
						}
					: {
							name: item.name
							serviceUri: item.serviceUri
							useAadAuth: false
							useCommonAlertSchema: item.?useCommonAlertSchema
						}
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
