locals {
  # Define tags which can be applied to multiple resources
  tags = {
    owner       = "nyxx",
    project     = "hub-spoke-lab"
    environment = "lab"
  }
  # Each entry becomes a spoke network. Address ranges must not overlap
  spokes = {
    app = {
      address_space   = ["10.1.0.0/16"]
      subnet_prefixes = ["10.1.1.0/24"]
      allow_rules = {
        AllowPing = {
          priority               = 100
          protocol               = "Icmp"
          source_address_prefix  = "10.2.0.0/16"
          destination_port_range = "*"
        }
        AllowSSH = {
          priority               = 110
          protocol               = "Tcp"
          source_address_prefix  = "10.2.0.0/16"
          destination_port_range = "22"
        }
      }
    }
    data = {
      address_space   = ["10.2.0.0/16"]
      subnet_prefixes = ["10.2.1.0/24"]
      allow_rules = {
        AllowPing = {
          priority               = 100
          protocol               = "Icmp"
          source_address_prefix  = "10.1.0.0/16"
          destination_port_range = "*"
        }
        AllowSSH = {
          priority               = 110
          protocol               = "Tcp"
          source_address_prefix  = "10.1.0.0/16"
          destination_port_range = "22"
        }
      }
    }
  }
  # Every spoke's address range, so rules cover new spokes automatically
  spoke_ranges = flatten([for spoke in local.spokes : spoke.address_space])
}
