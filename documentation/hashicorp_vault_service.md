# hashicorp_vault_service

[Back to resource list](../README.md#resources)

Manages a Vault server or agent systemd service.

Introduced: v5.0.0

## Actions

- `:create`
- `:delete`
- `:start`
- `:stop`
- `:restart`
- `:reload`
- `:enable`
- `:disable`

## Properties

| Name                   | Type          | Default                          | Description                                                         |
| ---------------------- | ------------- | -------------------------------- | ------------------------------------------------------------------- |
| `service_name`         | String        | `vault`                          | Vault service name                                                  |
| `config_type`          | Symbol, String| `:hcl`                           | Vault configuration type                                            |
| `systemd_unit_content` | String, Hash  | `default_vault_unit_content`     | Vault service systemd unit file content                             |
| `user`                 | String        | `vault`                          | Vault run-as user                                                   |
| `group`                | String        | `vault`                          | Vault run-as group                                                  |
| `config_file`          | String        | `/etc/vault.d/vault.(hcl\|json)` | Configuration file                                                  |
| `vault_mode`                 | Symbol, String| `:server`                        | Vault service operation type                                        |

## Generated unit options

- `config_dir` defaults to `/etc/vault.d`. Agents load `vault.hcl` or `vault.json` from this directory according to `config_type`. An explicit `config_file` wins.
- `single_file true` restricts a server to the selected file and requires a nonempty file before startup. The default server behaviour loads the entire directory.
- `limit_nofile` sets the positive file descriptor limit (default 65536).
- `restart_delay` sets the delay in seconds after failure (default 5, zero allowed).
- `stop_timeout` sets the positive shutdown timeout in seconds (default 30).

A custom `systemd_unit_content` replaces the entire generated unit.

## Examples

### HCL Server

```ruby
hashicorp_vault_service 'vault' do
  action %i(create enable start)
end
```

### JSON Server

```ruby
hashicorp_vault_service 'vault' do
  config_type :json
  single_file true
  config_dir '/srv/vault'
  limit_nofile 131072
  restart_delay 10
  stop_timeout 90
  action %i(create enable start)
end
```

### HCL Agent

```ruby
hashicorp_vault_service 'vault-agent' do
  vault_mode :agent

  action %i(create enable start)
end
```
