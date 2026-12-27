variable "name" {
  type        = string
  description = "Name of the spoke"
}

variable "address_space" {
  type        = list(string)
  description = "List of address spaces for the spokes virtual network"
}

variable "subnet_prefixes" {
  type        = list(string)
  description = "Address ranges for the workload subnet"
}

variable "location" {
  type        = string
  description = "Azure Location (UK West, West Europe etc)"
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group to store spoke and related components"
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to Azure Resources"
}

variable "hub_network_name" {
  type        = string
  description = "Name of the hub virtual network"
}

variable "hub_network_id" {
  type        = string
  description = "ID of the hub virtual network"
}

variable "allow_rules" {
  description = "Inbound traffic to allow, keyed by rule name"
  type = map(object({
    priority               = number
    protocol               = string
    source_address_prefix  = string
    destination_port_range = string
  }))
  validation {
    condition = alltrue([
      for rule in var.allow_rules : rule.priority >= 100 && rule.priority <= 4095
    ])
    error_message = "Each rule's priority must be between 100 and 4095."
  }
}

variable "ssh_public_key" {
  type        = string
  description = "SSH Key Public Value for connecting to servers"
}

variable "nva_private_ip" {
  type        = string
  description = "Private IP address of the NVA"
}
