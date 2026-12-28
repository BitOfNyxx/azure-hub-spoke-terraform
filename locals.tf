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
        AllowPingFromData = {
          priority               = 100
          protocol               = "Icmp"
          source_address_prefix  = "10.2.0.0/16"
          destination_port_range = "*"
        }
        AllowSSHFromData = {
          priority               = 110
          protocol               = "Tcp"
          source_address_prefix  = "10.2.0.0/16"
          destination_port_range = "22"
        }
        AllowPingFromMgmt = {
          priority               = 120
          protocol               = "Icmp"
          source_address_prefix  = "10.3.0.0/16"
          destination_port_range = "*"
        }
        AllowSSHFromMgmt = {
          priority               = 130
          protocol               = "Tcp"
          source_address_prefix  = "10.3.0.0/16"
          destination_port_range = "22"
        }
      }
    }
    data = {
      address_space   = ["10.2.0.0/16"]
      subnet_prefixes = ["10.2.1.0/24"]
      allow_rules = {
        AllowPingFromApp = {
          priority               = 100
          protocol               = "Icmp"
          source_address_prefix  = "10.1.0.0/16"
          destination_port_range = "*"
        }
        AllowSSHFromApp = {
          priority               = 110
          protocol               = "Tcp"
          source_address_prefix  = "10.1.0.0/16"
          destination_port_range = "22"
        }
        AllowPingFromMgmt = {
          priority               = 120
          protocol               = "Icmp"
          source_address_prefix  = "10.3.0.0/16"
          destination_port_range = "*"
        }
        AllowSSHFromMgmt = {
          priority               = 130
          protocol               = "Tcp"
          source_address_prefix  = "10.3.0.0/16"
          destination_port_range = "22"
        }
      }
    }
    mgmt = {
      address_space   = ["10.3.0.0/16"]
      subnet_prefixes = ["10.3.1.0/24"]
      allow_rules = {

      }
    }
  }
  # Every spoke's address range, so rules cover new spokes automatically
  spoke_ranges = flatten([for spoke in local.spokes : spoke.address_space])
}
