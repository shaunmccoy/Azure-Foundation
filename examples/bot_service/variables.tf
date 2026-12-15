variable "subscription_id" {
  description = "Subscription to deploy the example into."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "centralus"
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "EXAMPLE-LAB"
}

variable "tenant_id" {
  description = "Microsoft Entra tenant of the bot's identity (the tenant the subscription belongs to)."
  type        = string
}

variable "bot_name" {
  description = "Globally unique bot handle."
  type        = string
}

variable "bot_endpoint" {
  description = "HTTPS messaging endpoint of the bot application, e.g. https://example-bot.example.com/api/messages. Null registers the bot without one; set it once the application is hosted."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
