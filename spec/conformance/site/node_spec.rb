# frozen_string_literal: true

require_relative '../../../script/lib/conformance/result'
require_relative '../../../script/lib/conformance/site/node'

RSpec.describe Conformance::Site::Node do
  let(:fixtures) { File.expand_path('../../fixtures/conformance-site/results', __dir__) }
  let(:root) { described_class.new(name: 'wpt', path: '') }

  def add(file)
    result = Conformance::Result.read(File.join(fixtures, file))
    root.descend(result.path).results << result
  end

  describe '#descend' do
    it 'makes the folders on the way, each knowing its path' do
      node = root.descend('fetch/api/one.any.js')

      expect([node.name, node.path]).to eq(['one.any.js', 'fetch/api/one.any.js'])
    end

    it 'finds the node it made before' do
      node = root.descend('fetch/api/one.any.js')

      expect(root.descend('fetch/api/one.any.js')).to be(node)
    end
  end

  describe '#tally' do
    it 'adds up the results at and below a node' do
      add('Alpha/wpt-fetch-one.json')
      add('Alpha/wpt-fetch-two.json')

      expect(root.descend('fetch').tally).to have_attributes(passing: 7, failing: 2, not_run: 2)
    end
  end

  describe '#reported_paths' do
    it 'lists the nodes that have results' do
      add('Alpha/wpt-fetch-one.json')
      add('Alpha/wpt-referrer-policy.json')

      expect(root.reported_paths.sort).to eq(%w[fetch/api/one.any.js referrer-policy/a.html])
    end
  end

  describe '#collapsed' do
    it 'reads a chain of folders that only hold one folder as one' do
      add('Alpha/wpt-fetch-one.json')
      add('Alpha/wpt-fetch-two.json')
      label, node = root.descend('fetch').collapsed

      expect([label, node.path]).to eq(['fetch/api', 'fetch/api'])
    end

    it 'stops at a folder with a file in it' do
      add('Alpha/wpt-referrer-policy.json')

      expect(root.descend('referrer-policy').collapsed.first).to eq('referrer-policy')
    end
  end
end
