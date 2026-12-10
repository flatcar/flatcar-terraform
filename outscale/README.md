# Flatcar Provisioning Automation for Outscale

This example provisions Flatcar on [Outscale][outscale] using [Terraform][terraform].

## Features

- Deploy one or multiple servers.
- Per-server custom configuration via separate [Butane][butane] configuration.
- Creates its own Net, public subnet and public IPs, or deploys into an existing subnet.

## Prerequisites

1. [Terraform][terraform] 1.11 or later.
2. Outscale credentials: an access key and a secret key, either exported as `OSC_ACCESS_KEY` / `OSC_SECRET_KEY` or stored in a profile of `~/.osc/config.json`.
3. A Flatcar OMI in your region. Flatcar publishes an Outscale image (`flatcar_production_outscale_image.qcow2.gz`); follow the [Outscale guide][flatcar-outscale] to import it and note the OMI ID.
   The image must ship an Ignition that reads [Butane][butane] directly (Alpha 4890.0.0 or later): the configs are passed as is, without transpilation.

## HowTo

This will create a server in `eu-west-2` with a public IP.
See "Customisation" below for advanced settings.

1. Clone the repo and go to this directory. All the commands below run from here.
   ```shell
   git clone https://github.com/flatcar/flatcar-terraform.git
   cd flatcar-terraform/outscale
   ```
2. Create a `terraform.tfvars` file in this directory (`outscale/terraform.tfvars`) with at least the OMI ID.
   Terraform loads it automatically.
   ```hcl
   image_id = "ami-12345678"
   ```
3. Run
   ```shell
   terraform init
   ```
4. Edit [`server1.yaml`][server-1] and provide your own custom provisioning configuration in [Butane][butane] syntax.
5. Plan and apply.
   ```shell
   terraform plan
   terraform apply
   ```

Terraform prints the server IPs after deployment. Connect with the generated key, named after the cluster by default:

```shell
ssh -i .ssh/flatcar-terraform.pem core@<public_ip>
```

_NOTE_:
* Server IP addresses can be found at any moment after deployment by running `terraform output`.
* If you update server configuration(s) in `server-configs` or the keypair and re-run `terraform apply`, the instance will be **replaced**, since Ignition and the SSH key setup only run on first boot.
* The Butane configs are not checked by Terraform: a mistake only shows at boot, in the Ignition logs (`journalctl -t ignition`, or the VM console output).
* Each server configuration is a Terraform template with two variables: `${ssh_keys}` (the `ssh_keys` list, as JSON) and `${machine_name}`. Write `$${` to keep a literal `${`, for example in systemd units.

### Customisation

The provisioning automation can be customised via settings in `terraform.tfvars`:
  - `cluster_name`: Descriptive name of your cluster, used to generate server names.
    `flatcar-terraform` by default.
  - `machines`: Add more machines to your deployment.
    Each machine name must be unique and requires a respective `[NAME].yaml` server configuration in [`server-configs`](server-configs).
    The defaults create a single server named `flatcar-terraform-server1`.
  - `ssh_keys`: Additional SSH public keys to add to core user's `authorized_keys`.
  - `keypair_name`: Name of the Outscale keypair, `cluster_name` by default.
    Outscale generates it and its private key is stored in `.ssh/[keypair_name].pem`.
  - `create_keypair`: Set to `false` to use an existing keypair named `keypair_name` instead of creating one.
    Connect with your own private key; the `ssh_private_key` output is then not set.
  - `region`: Outscale region, `eu-west-2` by default.
  - `profile`: Profile of `~/.osc/config.json` to use instead of environment variables.
  - `vm_type`: VM type, `tinav6.c1r1p2` (1 vCPU, 1 GiB) by default.
  - `root_volume_size` / `root_volume_type`: root volume, `standard` with the size of the image by default.
    Outscale does not allow a volume smaller than the image.
  - `subnet_id`: Deploy into an existing subnet instead of creating a new Net.
  - `public_ip`: Attach a public IP to each machine, `true` by default.
    Set it to `false` if the subnet has no route to an internet service.
  - `ssh_cidrs`: IP ranges allowed to connect with SSH, `0.0.0.0/0` by default.
  - `server_configs_dir`: Directory holding the `[NAME].yaml` server configurations, to keep them outside of this example.
    [`server-configs`](server-configs) by default.
    For example, to point a machine to your own [Nebraska][nebraska] update server:
    ```yaml
    variant: flatcar
    version: 1.1.0
    storage:
      files:
        - path: /etc/flatcar/update.conf
          mode: 0644
          overwrite: true
          contents:
            inline: |
              SERVER=https://nebraska.example.com/v1/update/
              GROUP=stable
              MACHINE_ALIAS=${machine_name}
    ```

[butane]: https://www.flatcar.org/docs/latest/provisioning/config-transpiler/configuration/
[flatcar-outscale]: https://www.flatcar.org/docs/latest/deploy/cloud/outscale/
[nebraska]: https://github.com/flatcar/nebraska
[outscale]: https://outscale.com/
[server-1]: server-configs/server1.yaml
[terraform]: https://www.terraform.io/
