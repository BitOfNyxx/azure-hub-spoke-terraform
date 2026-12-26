locals {
  # Define tags which can be applied to multiple resources
  tags = {
    owner       = "nyxx",
    project     = "hub-spoke-lab"
    environment = "lab"
  }
  # Each entry becomes a spoke network. Address ranges must not overlap
  spokes = {
    app  = { address_space = ["10.1.0.0/16"], subnet_prefixes = ["10.1.1.0/24"] }
    data = { address_space = ["10.2.0.0/16"], subnet_prefixes = ["10.2.1.0/24"] }
  }
}
