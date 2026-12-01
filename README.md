<!-- BEGIN_TF_DOCS -->
# Terraform STACKIT SQLServer Flex module

Terraform module which provisions a [STACKIT SQLServer](https://registry.terraform.io/providers/stackitcloud/stackit/latest/docs/resources/sqlserverflex_instance) Flex instance, its databases and its users on [STACKIT](https://www.stackit.de/en/).

[![Terraform Registry](https://img.shields.io/github/v/release/terraform-stackit-modules/terraform-stackit-flex-sqlserver?label=registry&color=7B42BC&logo=terraform&logoColor=white&style=flat)](https://registry.terraform.io/modules/terraform-stackit-modules/flex-sqlserver/stackit/latest)
[![OpenTofu Registry](https://img.shields.io/badge/OpenTofu-Registry-FF643B?style=flat&logo=opentofu&logoColor=white)](https://search.opentofu.org/module/terraform-stackit-modules/flex-sqlserver/stackit/latest)
[![License](https://img.shields.io/github/license/terraform-stackit-modules/terraform-stackit-flex-sqlserver)](./LICENSE)

This repository is not from the official STACKIT organization.

> **Naming.** The repository is `terraform-stackit-flex-sqlserver` (readability), while the provider
> resources are `stackit_sqlserverflex_instance` / `stackit_sqlserverflex_database` /
> `stackit_sqlserverflex_user`.

## Usage

```hcl
module "flex_sqlserver" {
  source  = "terraform-stackit-modules/flex-sqlserver/stackit"
  version = ">= 1.0.0"

  project_id        = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
  name              = "app-sqlserver"
  sqlserver_version = "2022"
  flavor_id         = "4.16-Single"
  backup_schedule   = "0 0 * * *"
  retention_days    = 30

  storage = { class = "premium-perf2-stackit", size = 5 }
  network = { acl = ["0.0.0.0/0"] }

  users = {
    app = {
      username = "app_user"
      roles    = ["##STACKIT_DatabaseManager##"]
    }
  }

  databases = {
    app = {
      name  = "app_db"
      owner = "app_user"
    }
  }
}
```

## Composite module

- `modules/instance` — the `stackit_sqlserverflex_instance` (toggled by `create_instance`).
- `modules/database` — `stackit_sqlserverflex_database` entries (`for_each` over `databases`).
- `modules/user` — `stackit_sqlserverflex_user` entries (`for_each` over `users`).

The root wires them together and, when `create_instance = false`, targets an existing instance via
`instance_id`. Databases are created **after** users (`depends_on`) so a database `owner` exists.

## Examples

- [`basic`](./examples/basic) — minimal instance + one user + one database.
- [`complete`](./examples/complete) — prod-like: restricted ACL, longer retention, a database with
  explicit collation/compatibility, multiple users. Mirrors `complete-mssql` in terraform-aws-rds.
- [`replica`](./examples/replica) — high availability. NOTE: STACKIT SQLServer replication is
  carried by the **flavor** (pick a replicated flavor); there is no RDS-style `replicate_source_db`.
- [`encrypted`](./examples/encrypted) — storage encrypted with a STACKIT-KMS key-encryption-key,
  using the published `terraform-stackit-kms`, `terraform-stackit-service-account` and
  `terraform-stackit-authorization` modules. Storage encryption is in private preview on STACKIT.
  This example is not covered by Terratest (it requires access to the KMS encryption preview).

## Notes

- Generated user passwords are exposed via the **sensitive** `user_passwords` output.
- `users` / `databases` are maps keyed by a **stable identifier**; the instance\_id (known after
  apply) is only a resource attribute, never a `for_each` key.
- A database's `owner` must be an existing user — the module orders databases after users via
  `depends_on = [module.user]` (the owner is a plain string, so Terraform has no implicit
  dependency, and the STACKIT API returns 404 "owner not found" if the DB is created first).
- `retention_days` must be between 30 and 90.
- `encryption` wires a STACKIT-KMS key-encryption-key for storage encryption:
  `{ kek_key_id, kek_key_version, kek_keyring_id, service_account }`. The linked service account
  is used by the database service to access the key (see `terraform-stackit-service-account` and
  `terraform-stackit-kms`); a freshly created key is at version 1. See the
  [`encrypted`](./examples/encrypted) example.
- **The linked `service_account` must hold the `kms.admin` role on the project**
  (via the `terraform-stackit-authorization` module, backed by
  `stackit_authorization_project_role_assignment`, which requires the provider experiment
  `iam`). The SQLServer service impersonates it to unwrap the data key — a permission that
  `kms.reader` does NOT contain (`kms.key.version.decrypt`). Without the assignment, instance
  creation fails with `STACKIT_KMS_PLUGIN: KMS Error: Access Forbidden`. No Act-As assignment is
  needed for the database services (that pattern is SKE-only).

<!-- markdownlint-disable MD001 -->
### Contributing

This module follows the conventions of the `terraform-stackit-modules` organization. Before opening a PR:

1. [Install pre-commit](https://pre-commit.com/#install) and run `pre-commit install`.
2. Install the required tools: [tflint](https://github.com/terraform-linters/tflint), [tfsec](https://aquasecurity.github.io/tfsec/), [terraform-docs](https://github.com/terraform-docs/terraform-docs), [golang](https://go.dev/doc/install), [coreutils](https://www.gnu.org/software/coreutils/).
3. Run the checks: `pre-commit run -a`.

**Do not manually edit `README.md`** — it is generated by `terraform-docs` from this file and the module's inputs/outputs.

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3 |
| <a name="requirement_stackit"></a> [stackit](#requirement\_stackit) | >= 0.113.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_database"></a> [database](#module\_database) | ./modules/database | n/a |
| <a name="module_instance"></a> [instance](#module\_instance) | ./modules/instance | n/a |
| <a name="module_user"></a> [user](#module\_user) | ./modules/user | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | STACKIT project ID to which the SQLServer Flex instance, databases and users are associated. | `string` | n/a | yes |
| <a name="input_backup_schedule"></a> [backup\_schedule](#input\_backup\_schedule) | Cron expression for the backup schedule, e.g. "0 0 * * *". | `string` | `null` | no |
| <a name="input_create_instance"></a> [create\_instance](#input\_create\_instance) | Whether to create the SQLServer Flex instance. Set to false to manage databases/users against an existing instance provided via `instance_id`. | `bool` | `true` | no |
| <a name="input_databases"></a> [databases](#input\_databases) | Map of databases to create, keyed by a stable identifier. Each value:<br/>  - `name`          : database name.<br/>  - `owner`         : username of the database owner (a user created via `users`, or existing).<br/>  - `collation`     : optional collation, e.g. "SQL\_Latin1\_General\_CP1\_CI\_AS".<br/>  - `compatibility` : optional compatibility level, e.g. 160.<br/>Databases are created AFTER users (depends\_on) so a database owner already exists. | <pre>map(object({<br/>    name          = string<br/>    owner         = string<br/>    collation     = optional(string)<br/>    compatibility = optional(number)<br/>  }))</pre> | `{}` | no |
| <a name="input_encryption"></a> [encryption](#input\_encryption) | Storage encryption of the SQLServer Flex instance with a STACKIT-KMS key-encryption-key:<br/>  `{ kek_key_id, kek_key_version, kek_keyring_id, service_account }`.<br/>`service_account` is the service account linked to the key — the database service uses it to<br/>access the key inside STACKIT-KMS (see the `terraform-stackit-service-account` module).<br/>A freshly created key is at version 1 (see the `terraform-stackit-kms` module).<br/>Only effective at creation; see the `encrypted` example. | <pre>object({<br/>    kek_key_id      = string<br/>    kek_key_version = string<br/>    kek_keyring_id  = string<br/>    service_account = string<br/>  })</pre> | `null` | no |
| <a name="input_flavor_id"></a> [flavor\_id](#input\_flavor\_id) | The flavor ID, e.g. "4.16-Single". List available flavors with the `stackit_sqlserverflex_flavors` data source. | `string` | `null` | no |
| <a name="input_instance_id"></a> [instance\_id](#input\_instance\_id) | ID of an existing SQLServer Flex instance. Used for databases/users when `create_instance` is false. | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Instance name. | `string` | `null` | no |
| <a name="input_network"></a> [network](#input\_network) | Network configuration: `{ acl = [<CIDR>...], access_scope = "PUBLIC"|"SNA" }`. Recommended to set to avoid future breaking changes. | <pre>object({<br/>    acl          = optional(list(string))<br/>    access_scope = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_region"></a> [region](#input\_region) | The resource region. If not defined, the provider region is used. | `string` | `null` | no |
| <a name="input_retention_days"></a> [retention\_days](#input\_retention\_days) | Days (30 to 90) the backup files are retained before cleanup. | `number` | `null` | no |
| <a name="input_sqlserver_version"></a> [sqlserver\_version](#input\_sqlserver\_version) | The SQLServer version, e.g. "2022". | `string` | `null` | no |
| <a name="input_storage"></a> [storage](#input\_storage) | Storage configuration: `{ class = <storage class>, size = <GB> }`. | <pre>object({<br/>    class = optional(string)<br/>    size  = optional(number)<br/>  })</pre> | `null` | no |
| <a name="input_users"></a> [users](#input\_users) | Map of users to create, keyed by a stable identifier. Each value:<br/>  - `username`            : the user name.<br/>  - `roles`               : set of access roles (STACKIT default roles like<br/>                            `##STACKIT_DatabaseManager##`, `##STACKIT_LoginManager##`, ...).<br/>  - `rotate_when_changed` : optional map whose change forces password rotation.<br/>Generated passwords are exposed via the `user_passwords` output (sensitive). | <pre>map(object({<br/>    username            = string<br/>    roles               = set(string)<br/>    rotate_when_changed = optional(map(string))<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_database_ids"></a> [database\_ids](#output\_database\_ids) | Map of database key to database ID. |
| <a name="output_edition"></a> [edition](#output\_edition) | The edition of the SQLServer instance (null when the instance is not created by this module). |
| <a name="output_instance_id"></a> [instance\_id](#output\_instance\_id) | The ID of the SQLServer Flex instance (created, or the provided instance\_id when create\_instance is false). |
| <a name="output_user_ids"></a> [user\_ids](#output\_user\_ids) | Map of user key to user ID. |
| <a name="output_user_passwords"></a> [user\_passwords](#output\_user\_passwords) | Map of user key to generated password. Sensitive. |
<!-- END_TF_DOCS -->
