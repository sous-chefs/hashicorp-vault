# frozen_string_literal: true

require 'spec_helper'

describe 'Vault HCL template helpers' do
  platform 'ubuntu', '24.04'
  recipe { hashicorp_vault_config_listener 'tcp' }

  let(:renderer) do
    chef_run
    Object.new.extend(Vault::Cookbook::TemplateHelpers)
  end

  it 'retains empty lists and decimal values' do
    expect(renderer.vault_hcl_value([])).to eq('[]')
    expect(renderer.vault_hcl_value(0.25)).to eq('0.25')
    expect(renderer.vault_hcl_value([false, 2, 'three'])).to eq('[false, 2, "three"]')
  end

  it 'rejects conflicting string and symbol keys' do
    expect { renderer.vault_hcl_settings('address' => 'one', address: 'two') }.to raise_error(ArgumentError, /Duplicate HCL/)
  end

  it 'omits unsupported values from error messages' do
    expect { renderer.vault_hcl_value(:private_example) }.to raise_error(ArgumentError, 'Unsupported HCL value type Symbol')
  end
end
