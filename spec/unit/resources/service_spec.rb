# frozen_string_literal: true

require 'spec_helper'

describe 'hashicorp_vault_service' do
  step_into :hashicorp_vault_service
  platform 'centos'

  context 'create a vault service and verify service is created properly' do
    recipe do
      hashicorp_vault_service 'vault' do
        action %i(create enable start)
      end
    end

    describe 'creates systemd unit file' do
      it { is_expected.to create_systemd_unit('vault.service') }
    end

    describe 'enables and starts service' do
      it { is_expected.to enable_service('vault') }
      it { is_expected.to start_service('vault') }
    end
  end

  context 'delete a service with an explicit name' do
    recipe do
      hashicorp_vault_service 'resource-name' do
        service_name 'custom-vault.service'
        action :delete
      end
    end

    it { is_expected.to stop_service('custom-vault') }
    it { is_expected.to disable_service('custom-vault') }
    it { is_expected.to delete_systemd_unit('custom-vault.service') }
  end

  context 'with a JSON agent in a separate configuration directory' do
    recipe do
      hashicorp_vault_service 'agent' do
        vault_mode :agent
        config_type :json
        config_dir '/srv/agent'
      end
    end

    it 'checks and loads the same JSON file' do
      unit = chef_run.systemd_unit('vault-agent.service').content
      expect(unit['Unit']['ConditionFileNotEmpty']).to eq(['/srv/agent/vault.json'])
      expect(unit['Service']['ExecStart']).to eq('/usr/bin/vault agent -config=/srv/agent/vault.json')
    end
  end

  context 'with a server sharing its configuration directory' do
    recipe do
      hashicorp_vault_service 'vault' do
        single_file true
        config_file '/etc/vault.d/tenant.hcl'
        restart_delay 0
        stop_timeout 90
        limit_nofile 131072
      end
    end

    it 'limits the server to one file and applies the custom service limits' do
      unit = chef_run.systemd_unit('vault.service').content
      expect(unit['Unit']['ConditionFileNotEmpty']).to eq(['/etc/vault.d/tenant.hcl'])
      expect(unit['Unit']).not_to have_key('ConditionPathIsDirectory')
      expect(unit['Service']).to include('ExecStart' => '/usr/bin/vault server -config=/etc/vault.d/tenant.hcl',
                                         'RestartSec' => 0, 'TimeoutStopSec' => 90, 'LimitNOFILE' => 131072)
    end
  end

  context 'with default server settings' do
    recipe { hashicorp_vault_service 'vault' }

    it 'preserves directory loading and existing limits' do
      unit = chef_run.systemd_unit('vault.service').content
      expect(unit['Unit']['ConditionPathIsDirectory']).to eq(['/etc/vault.d'])
      expect(unit['Service']).to include('ExecStart' => '/usr/bin/vault server -config=/etc/vault.d',
                                         'RestartSec' => 5, 'TimeoutStopSec' => 30, 'LimitNOFILE' => 65536)
    end
  end

  { restart_delay: -1, stop_timeout: 0, limit_nofile: 0 }.each do |property, value|
    context "with invalid #{property}" do
      recipe do
        hashicorp_vault_service 'vault' do
          public_send(property, value)
        end
      end

      it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
    end
  end
end
