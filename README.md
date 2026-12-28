# Azure hub-and-spoke in Terraform

A small hub-and-spoke network in Azure, written entirely in Terraform. I've worked with this design in my day job, and I'm building it here from scratch to learn Terraform properly.

> **Status:** in progress. The network works end to end, with traffic between the spokes routed through a VM in the hub, and the Terraform state is stored in Azure. A pipeline comes next.

## Design

```mermaid
graph TD
    hub["Hub<br/>10.0.0.0/16<br/>Routing VM: 10.0.1.4"]
    app["Spoke: app<br/>10.1.0.0/16<br/>1 VM"]
    data["Spoke: data<br/>10.2.0.0/16<br/>1 VM"]
    hub <-->|peering| app
    hub <-->|peering| data
```

| Network | Address space | Subnet |
| --- | --- | --- |
| Hub | 10.0.0.0/16 | `snet-nva` 10.0.1.0/24 |
| Spoke `app` | 10.1.0.0/16 | `snet-workload` 10.1.1.0/24 |
| Spoke `data` | 10.2.0.0/16 | `snet-workload` 10.2.1.0/24 |

Each spoke has its own network security group. It allows ping and SSH from the other spoke, and blocks all other inbound traffic from inside the network. The hub has one too, which lets the same traffic pass through the hub VM but blocks the spokes from connecting to the VM itself. None of the VMs has a public IP address.

## How traffic gets from spoke to spoke

Azure peering doesn't pass traffic along, so `app` and `data` can't reach each other just because both are peered with the hub. A packet from `app` to `data` takes this path:

1. The route table on `app`'s subnet sends anything for `10.0.0.0/8` to the hub VM at `10.0.1.4`.
2. The hub's network security group checks that it is ping or SSH from one spoke to another. The packet is still addressed to `data`, not to the hub VM.
3. The hub VM forwards it. This has to be allowed twice: on its network interface in Azure, and in the Linux kernel, which cloud-init sets on first boot.
4. `data`'s peering accepts it because `allow_forwarded_traffic` is on. Without that, Azure drops traffic that didn't start in the hub.
5. `data`'s network security group checks that it is ping or SSH from `app`.

The reply takes the same path back.

### Proof

Pinging `data` from `app`. The TTL starts at 64, and 63 shows that it passed through one router:

```text
64 bytes from 10.2.1.4: icmp_seq=1 ttl=63 time=3.58 ms
64 bytes from 10.2.1.4: icmp_seq=2 ttl=63 time=0.805 ms
64 bytes from 10.2.1.4: icmp_seq=3 ttl=63 time=1.09 ms
3 packets transmitted, 3 received, 0% packet loss
```

The same ping with the hub VM stopped:

```text
3 packets transmitted, 0 received, 100% packet loss
```

Trying port 22 from `app` shows that the spokes can go through the hub VM but not connect to it:

```text
Connection to 10.2.1.4 22 port [tcp/ssh] succeeded!
nc: connect to 10.0.1.4 port 22 (tcp) timed out
```

## How the code is organised

| File | What it does |
| --- | --- |
| `providers.tf` | Azure provider and version, and where the state is stored |
| `variables.tf` | Region, which defaults to UK West, and the SSH public key |
| `locals.tf` | Tags, the map that describes each spoke, and a list of all the spokes' address ranges |
| `main.tf` | Resource group |
| `network.tf` | Hub network and subnet |
| `nva.tf` | Hub VM that routes traffic between the spokes, and its security rules |
| `nva-cloud-init.yaml` | Turns on IP forwarding when the hub VM first starts |
| `spokes.tf` | Calls the spoke module once for each entry in the map |
| `outputs.tf` | ID of the hub network |
| `modules/spoke` | Everything a spoke needs: network, subnet, peerings, security rules, routes and a VM |

To add another spoke, add an entry to `spokes` in `locals.tf`. The module creates the rest.

## Run it

You need [Terraform](https://developer.hashicorp.com/terraform/install), the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) and an Azure subscription.

Sign in, and tell Terraform which subscription to use:

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
```

Create a file called `terraform.tfvars` with an SSH public key for the VMs. Git ignores this file:

```hcl
ssh_public_key = "ssh-ed25519 AAAA..."
```

The state is kept in Azure Storage. To use your own, change the `backend` block in `providers.tf` to point at your storage account. To keep the state on your own machine instead, delete the block.

Download the provider and preview the changes:

```bash
terraform init
terraform plan
```

Build it:

```bash
terraform apply
```

Test the route between the spokes. This runs inside the VM through Azure, so nothing needs SSH open. Use the `data` VM's address if yours is different:

```bash
az vm run-command invoke -g rg-hubspoke-lab-ukw -n vm-app-lab-ukw \
  --command-id RunShellScript --scripts "ping -c 3 10.2.1.4"
```

Remove it all when you've finished:

```bash
terraform destroy
```

## Cost

The three VMs are what costs money, at roughly $0.06 an hour each plus a small amount for their disks. They're billed for as long as they exist, so run `terraform destroy` when you've finished. Networks, subnets, route tables and network security groups are free, and peering is charged by the amount of data sent.

## Decisions

- **A small VM instead of Azure Firewall.** It shows the same routing idea for much less. In production I would use a managed firewall, because one VM is a single point of failure.
- **Remote state in Azure Storage.** It's locked while Terraform runs, versioned so an older copy can be restored, and reached by signing in rather than with a shared key. The storage account is created outside this project, so `terraform destroy` can't delete it.
- **UK West and `Standard_F1als_v7`.** My subscription allows 4 vCPUs in a region, so three VMs need a 1 vCPU size. None were available to it in UK South.
- **One module for both spokes.** Each spoke is written once and created from a map, so a fix or a new rule reaches all of them.
- **Security rules as data.** The allow rules live next to each spoke's address range in `locals.tf`. The module rejects any rule with a priority outside 100 to 4095, because 4096 is taken by the deny rule.
- **Deny by default inside the network.** Azure's default rules let peered networks reach each other on any port. A deny rule at priority 4096 overrides that, and anything allowed has to be listed.

## Next steps

- [x] Route traffic between the spokes through a small VM in the hub
- [x] Add a network security group to the hub
- [x] Move the Terraform state into Azure Storage
- [ ] Check every pull request with GitHub Actions
