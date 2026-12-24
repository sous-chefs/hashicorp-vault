# frozen_string_literal: true

#
# Cookbook:: hashicorp-vault
# Resource:: config
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

provides :hashicorp_vault_config
unified_mode true

include Vault::Cookbook::Helpers

deprecated_property_alias 'config_location', 'config_file', 'The config_location property was renamed config_file in the 5.0 release of this cookbook. Please update your cookbooks to use the new property name.'

property :owner, String,
          default: lazy { default_vault_user },
          description: 'Set to override default vault user. Defaults to vault.'

property :group, String,
          default: lazy { default_vault_group },
          description: 'Set to override default vault group. Defaults to vault.'

property :mode, String,
          default: '0640',
          description: 'Set to override default vault config file mode. Defaults to 0640.'

property :config_file, String,
          default: lazy { default_vault_config_file(:json) },
          description: 'Set to override vault configuration file. Defaults to /etc/vault.d/vault.json',
          desired_state: false

property :cookbook, String,
          default: 'hashicorp-vault',
          description: 'Template source cookbook for the HCL configuration type.',
          desired_state: false

property :template, String,
          default: 'vault/hcl.erb',
          description: 'Template source file for the HCL configuration type.',
          desired_state: false

property :sensitive, [true, false],
          default: true,
          description: 'Ensure that sensitive resource data is not output by Chef Infra Client.',
          desired_state: false

property :config, Hash,
          default: lazy { default_vault_config_json },
          description: 'Vault server configuration as a ruby Hash.'

property :remove_default_hcl, [true, false],
          default: lazy { config_file == default_vault_config_file(:json) },
          description: 'Remove the package HCL file after writing the default JSON configuration.'

action_class do
  def canonical_json(value)
    case value
    when Hash
      normalized = value.transform_keys(&:to_s)
      raise ArgumentError, 'Duplicate Vault JSON key after string conversion' unless normalized.size == value.size

      normalized.sort.to_h.transform_values { |child| canonical_json(child) }
    when Array
      value.map { |child| canonical_json(child) }
    else
      value
    end
  end
end

action :create do
  require 'json'
  rendered = JSON.pretty_generate(canonical_json(new_resource.config)).concat("\n")

  directory ::File.dirname(new_resource.config_file) do
    owner new_resource.owner
    group new_resource.group
    mode '0750'
    recursive true
    not_if { ::File.directory?(::File.dirname(new_resource.config_file)) }
  end

  file new_resource.config_file do
    content rendered
    owner new_resource.owner
    group new_resource.group
    mode new_resource.mode
    sensitive new_resource.sensitive
    backup false
  end

  if new_resource.remove_default_hcl && new_resource.config_file != '/etc/vault.d/vault.hcl'
    file '/etc/vault.d/vault.hcl' do
      sensitive true
      backup false
      action :delete
    end
  end
end

action :delete do
  file new_resource.config_file do
    sensitive new_resource.sensitive
    backup false
    action :delete
  end
end
