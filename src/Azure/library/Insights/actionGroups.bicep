metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Insights/actionGroups resources.'

/* TYPES */

@description('A webhook receiver authenticated with Microsoft Entra ID.')
@export()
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
@export()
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
@export()
type WebhookReceiver =
	| EntraAuthWebhookReceiver
	| KeyAuthWebhookReceiver
