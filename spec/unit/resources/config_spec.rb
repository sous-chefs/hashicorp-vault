# frozen_string_literal: true

require 'spec_helper'

describe 'hashicorp_vault_config' do
  step_into :hashicorp_vault_config
  platform 'ubuntu', '24.04'

  context 'with a custom instance' do
    recipe do
      hashicorp_vault_config 'example' do
        config_file '/srv/example/config/vault.json'
        mode '0600'
        owner 'example'
        group 'example'
        config(ui: false, 'listener' => [{ z: 1, 'a' => 2 }, { a: 0 }])
      end
    end

    it 'manages directory and file permissions independently' do
      expect(chef_run).to create_directory('/srv/example/config').with(owner: 'example', group: 'example', mode: '0750', recursive: true)
      expect(chef_run).to create_file('/srv/example/config/vault.json').with(owner: 'example', group: 'example', mode: '0600', sensitive: true, backup: false)
    end

    it 'sorts nested keys without reordering listeners' do
      parsed = JSON.parse(chef_run.file('/srv/example/config/vault.json').content)
      expect(parsed.keys).to eq(%w(listener ui))
      expect(parsed['listener'].first.keys).to eq(%w(a z))
      expect(parsed['listener'].map { |item| item['a'] }).to eq([2, 0])
    end

    it { is_expected.not_to delete_file('/etc/vault.d/vault.hcl') }
    it { is_expected.not_to install_chef_gem('deepsort') }
  end

  context 'with default package paths' do
    recipe { hashicorp_vault_config 'vault' }

    it { is_expected.to create_file('/etc/vault.d/vault.json').with(mode: '0640') }
    it { is_expected.to delete_file('/etc/vault.d/vault.hcl').with(sensitive: true, backup: false) }
  end

  context 'when preserving an existing HCL file' do
    recipe do
      hashicorp_vault_config 'vault' do
        remove_default_hcl false
      end
    end

    it { is_expected.not_to delete_file('/etc/vault.d/vault.hcl') }
  end

  context 'with conflicting keys' do
    recipe do
      hashicorp_vault_config 'vault' do
        config(listener: { address: 'one', 'address' => 'two' })
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /Duplicate Vault JSON key/) }
  end

  context 'when removing a file' do
    recipe do
      hashicorp_vault_config 'vault' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/vault.d/vault.json').with(sensitive: true, backup: false) }
    it { is_expected.not_to delete_file('/etc/vault.d/vault.hcl') }
  end

  context 'when sharing an existing parent directory' do
    recipe do
      hashicorp_vault_config 'vault' do
        config_file '/etc/example-vault.json'
      end
    end

    it { is_expected.not_to create_directory('/etc') }
    it { is_expected.to create_file('/etc/example-vault.json') }
  end
end
