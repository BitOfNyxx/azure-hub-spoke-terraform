# Defines location variable, default of UK South but can be over written without touching code
variable "location" {
  type        = string
  description = "Default location value for Azure resources"
  default     = "UK South"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH Key Public Value for connecting to servers"
}
