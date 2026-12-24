# Define tags which can be applied to multiple resources
locals {
  tags = {
    owner   = "nyxx",
    project = "hub-spoke-lab"
  }
  spokes = {
    app  = { address_space = ["10.1.0.0/16"], subnet_prefixes = ["10.1.1.0/24"] }
    data = { address_space = ["10.2.0.0/16"], subnet_prefixes = ["10.2.1.0/24"] }
  }
}
