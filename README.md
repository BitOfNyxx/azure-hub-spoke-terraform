# Azure hub-and-spoke in Terraform

A small hub-and-spoke network in Azure, written entirely in Terraform. I've worked with this design in my day job, and I'm building it here from scratch to learn Terraform properly.

> **Status:** in progress. The networks, peerings and security rules are built and working. Routing between the spokes comes next, so they can't reach each other yet.

## Design

```mermaid
graph TD
    hub["Hub<br/>10.0.0.0/16"]
    app["Spoke: app<br/>10.1.0.0/16"]
    data["Spoke: data<br/>10.2.0.0/16"]
    hub <-->|peering| app
    hub <-->|peering| data
```

| Network | Address space | Subnet |
| --- | --- | --- |
| Hub | 10.0.0.0/16 | `snet-nva` 10.0.1.0/24 |
| Spoke `app` | 10.1.0.0/16 | `snet-workload` 10.1.1.0/24 |
| Spoke `data` | 10.2.0.0/16 | `snet-workload` 10.2.1.0/24 |

Each spoke has its own network security group. It allows ping and SSH from the other spoke, and blocks all other inbound traffic from inside the network.

## How the code is organised

| File | What it does |
| --- | --- |
| `providers.tf` | Azure provider and version |
| `variables.tf` | Region, which defaults to UK South |
| `locals.tf` | Tags, and the map that describes each spoke |
| `main.tf` | Resource group |
| `network.tf` | Hub network and subnet |
| `spokes.tf` | Calls the spoke module once for each entry in the map |
| `outputs.tf` | ID of the hub network |
| `modules/spoke` | Everything a spoke needs: network, subnet, peerings and security rules |

To add another spoke, add an entry to `spokes` in `locals.tf`. The module creates the rest.

## Run it

You need [Terraform](https://developer.hashicorp.com/terraform/install), the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) and an Azure subscription.

Sign in, and tell Terraform which subscription to use:

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
```

Download the provider and preview the changes:

```bash
terraform init
terraform plan
```

Build it:

```bash
terraform apply
```

Remove it all when you've finished:

```bash
terraform destroy
```

## Cost

Virtual networks, subnets and network security groups are free. Peering is charged by the amount of data sent, so it costs nothing while the networks are empty.

## Decisions

- **One module for both spokes.** Each spoke is written once and created from a map, so a fix or a new rule reaches all of them.
- **Security rules as data.** The allow rules live next to each spoke's address range in `locals.tf`. The module rejects any rule with a priority outside 100 to 4095, because 4096 is taken by the deny rule.
- **Deny by default inside the network.** Azure's default rules let peered networks reach each other on any port. A deny rule at priority 4096 overrides that, and anything allowed has to be listed.

## Next steps

- [ ] Route traffic between the spokes through a small VM in the hub
- [ ] Move the Terraform state into Azure Storage
- [ ] Check every pull request with GitHub Actions
