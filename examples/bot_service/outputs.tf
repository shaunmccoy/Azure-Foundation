output "bot_id" {
  description = "Bot resource ID."
  value       = module.bot.id
}

output "bot_identity_id" {
  description = "Resource ID of the bot's user-assigned identity. Attach it to the application that hosts the bot."
  value       = module.bot_identity.id
}

output "bot_identity_client_id" {
  description = "Client ID of the bot's identity: the MicrosoftAppId setting of the bot application."
  value       = module.bot_identity.client_id
}
