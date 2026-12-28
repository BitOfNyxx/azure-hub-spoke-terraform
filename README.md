# Azure hub-and-spoke in Terraform

A small hub-and-spoke network in Azure, written entirely in Terraform. I've worked with this design in my day job, and I'm building it here from scratch to learn Terraform properly.

> **Status:** working. Traffic between the spokes is routed through a VM in the hub, the Terraform state is stored in Azure, and GitHub Actions checks and plans every pull request.

## Design

```mermaid
graph TD
    hub["Hub<br/>10.0.0.0/16<br/>Routing VM: 10.0.1.4"]
    app["Spoke: app<br/>10.1.0.0/16<br/>1 VM"]
    data["Spoke: data<br/>10.2.0.0/16<br/>1 VM"]
    mgmt["Spoke: mgmt<br/>10.3.0.0/16<br/>1 VM"]
    hub <-->|peering| app
    hub <-->|peering| data
    hub <-->|peering| mgmt
```

| Network | Address space | Subnet |
| --- | --- | --- |
| Hub | 10.0.0.0/16 | `snet-nva` 10.0.1.0/24 |
| Spoke `app` | 10.1.0.0/16 | `snet-workload` 10.1.1.0/24 |
| Spoke `data` | 10.2.0.0/16 | `snet-workload` 10.2.1.0/24 |
| Spoke `mgmt` | 10.3.0.0/16 | `snet-workload` 10.3.1.0/24 |

Each spoke has its own network security group, which blocks all inbound traffic from inside the network unless a rule allows it. `app` and `data` allow ping and SSH from each other and from `mgmt`. `mgmt` allows nothing in, so it can connect to the other spokes but they can't connect to it. The hub has one too, which lets the same traffic pass through the hub VM but blocks the spokes from connecting to the VM itself. None of the VMs has a public IP address.

## How traffic gets from spoke to spoke

Azure peering doesn't pass traffic along, so the spokes can't reach each other just because they are all peered with the hub. A packet from `app` to `data` takes this path:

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

Pinging `data` from `mgmt` works, but pinging `mgmt` from `app` doesn't:

```text
64 bytes from 10.2.1.4: icmp_seq=1 ttl=63 time=18.5 ms
3 packets transmitted, 3 received, 0% packet loss
```

```text
PING 10.3.1.4 (10.3.1.4) 56(84) bytes of data.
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
| `.github/workflows/ci.yml` | Checks and plans each pull request |

To add another spoke, add an entry to `spokes` in `locals.tf`, and the module creates everything it needs. If the other spokes should accept traffic from it, add that to their `allow_rules` as well.

## Set up

You only need to do this once, apart from the `export` line in step 3.

**1. Install the tools.** You need [Terraform](https://developer.hashicorp.com/terraform/install), the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) and an Azure subscription.

**2. Get the code:**

```bash
git clone https://github.com/BitOfNyxx/azure-hub-spoke-terraform.git
cd azure-hub-spoke-terraform
```

**3. Sign in, and tell Terraform which subscription to use.** The `export` line is needed again in each new terminal:

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
```

**4. Add an SSH public key for the VMs.** Create a file called `terraform.tfvars`, which Git ignores:

```hcl
ssh_public_key = "ssh-ed25519 AAAA..."
```

**5. Choose where to keep the state.** The `backend` block in `providers.tf` points at my storage account, which only I can use. Either delete the block to keep the state on your own machine, or create your own storage as below.

<details>
<summary>Create your own state storage</summary>

Pick a name that is unique across Azure, using only lowercase letters and numbers:

```bash
STATE_ACCOUNT=youraccountname

az provider register --namespace Microsoft.Storage --wait
az group create --name rg-tfstate-ukw --location ukwest
az storage account create --name $STATE_ACCOUNT --resource-group rg-tfstate-ukw \
  --location ukwest --sku Standard_LRS --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false
az storage container-rm create --storage-account $STATE_ACCOUNT \
  --resource-group rg-tfstate-ukw --name tfstate
az storage account blob-service-properties update --account-name $STATE_ACCOUNT \
  --resource-group rg-tfstate-ukw --enable-versioning true
```

Give yourself access to the files inside it. Being Owner of the subscription isn't enough:

```bash
az role assignment create \
  --assignee-object-id "$(az ad signed-in-user show --query id -o tsv)" \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "$(az storage account show --name $STATE_ACCOUNT --resource-group rg-tfstate-ukw --query id -o tsv)/blobServices/default/containers/tfstate"
```

Then change `storage_account_name` in `providers.tf` to your account's name. The role can take a few minutes to start working.

</details>

**6. Check that you can create the VMs.** Some subscriptions can't use every size in every region. This should list `Standard_F1als_v7`:

```bash
az vm list-skus --location ukwest --size Standard_F1als_v7 --output table
```

If it comes back empty, change the default region in `variables.tf`, or the VM size in `nva.tf` and `modules/spoke/vm.tf`.

## Run it

Download the provider and preview the changes:

```bash
terraform init
terraform plan
```

If Git then shows `.terraform.lock.hcl` as changed, your machine uses a different operating system or processor from the ones already recorded, which are Apple Silicon Macs and Intel or AMD Linux. Terraform has added the provider's checksums for yours, for example ARM Linux in a VM on a Mac. That is expected. To undo it, run `git restore .terraform.lock.hcl`.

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

## Pipeline

Changes to `main` go through a pull request, where GitHub Actions runs two jobs:

| Job | What it does | Access to Azure |
| --- | --- | --- |
| `check` | Checks the formatting and that the code is valid. It has to pass before a pull request can be merged. | None |
| `plan` | Runs `terraform plan` against the shared state, to show what the change would do | Read-only |

There is no Azure password stored in GitHub. The `plan` job signs in with OpenID Connect: GitHub gives it a short-lived signed token, and Azure accepts it only from this repository's pull requests.

The pipeline never changes anything in Azure. I run `terraform apply` myself.

If you copy this repository, `check` works as it is. `plan` needs your own Azure identity and these repository secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` and `SSH_PUBLIC_KEY`.

## Cost

The four VMs are what costs money, at roughly $0.06 an hour each plus a small amount for their disks. They're billed for as long as they exist, so run `terraform destroy` when you've finished. Networks, subnets, route tables and network security groups are free, and peering is charged by the amount of data sent.

## Decisions

- **A small VM instead of Azure Firewall.** It shows the same routing idea for much less. In production I would use a managed firewall, because one VM is a single point of failure.
- **Remote state in Azure Storage.** It's locked while Terraform runs, versioned so an older copy can be restored, and reached by signing in rather than with a shared key. The storage account is created outside this project, so `terraform destroy` can't delete it.
- **UK West and `Standard_F1als_v7`.** My subscription allows 4 vCPUs in a region, so four VMs need a 1 vCPU size. None were available to it in UK South.
- **One module for every spoke.** Each spoke is written once and created from a map, so a fix or a new rule reaches all of them.
- **Security rules as data.** The allow rules live next to each spoke's address range in `locals.tf`. The module rejects any rule with a priority outside 100 to 4095, because 4096 is taken by the deny rule.
- **Deny by default inside the network.** Azure's default rules let peered networks reach each other on any port. A deny rule at priority 4096 overrides that, and anything allowed has to be listed.
- **A read-only pipeline.** Its identity has `Reader` on the subscription and `Storage Blob Data Reader` on the state container. It can't take the state lock with that access, so it plans with `-lock=false`, which is safe because a plan doesn't change the state.
- **Azure IDs kept as secrets.** They aren't passwords, but this repository is public and so are its logs. GitHub hides the values of secrets in them.

## Next steps

- [x] Route traffic between the spokes through a small VM in the hub
- [x] Add a network security group to the hub
- [x] Move the Terraform state into Azure Storage
- [x] Check every pull request with GitHub Actions
- [x] Add a management spoke that can reach the others but can't be reached
