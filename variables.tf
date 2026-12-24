# Defines location variable, default of UK South but can be over written without touching code
variable "location" {
  type        = string
  description = "Default location value for Azure resources"
  default     = "UK South"
}
