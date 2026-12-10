# frozen_string_literal: true

require_relative '../../../script/lib/conformance/result'
require_relative '../../../script/lib/conformance/site/expected_failures'
require_relative '../../../script/lib/conformance/site/spec'

RSpec.describe Conformance::Site::ExpectedFailures do
  let(:fixtures) { File.expand_path('../../fixtures/conformance-site', __dir__) }

  def result(file) = Conformance::Result.read(File.join(fixtures, 'results', file))

  def spec_of(*files)
    first = result(files.first)
    spec = Conformance::Site::Spec.new(name: first.name, area: first.area, suite: first.suite, revision: first.revision)
    files.each { spec.add(result(it)) }
    spec
  end

  def failures(package)
    described_class.new(folder: File.join(fixtures, 'repo/Packages', package, 'Tests/ExpectedFailures'))
  end

  it 'reads every list, one test per line' do
    expect(failures('Beta').lists).to eq(
      'built-ins/Map'         => ['Map/groupBy.js strict', 'Map/groupBy.js sloppy'],
      'round-trip/tests1.dat' => ['not a conformance row']
    )
  end

  it 'places a list that names a reported file, with the suite in front' do
    spec = spec_of('Alpha/wpt-fetch-one.json', 'Alpha/wpt-fetch-two.json')
    failures('Alpha').place([spec])
    names = spec.root.descend('fetch/api/one.any.js').failing_names

    expect(names).to eq(['redirect follows a 301', 'redirect follows a 302'])
  end

  it 'places a list that starts where a reported directory ends' do
    spec = spec_of('Beta/test262-built-ins.json')
    failures('Beta').place([spec])
    names = spec.root.descend('test/built-ins/Map').failing_names

    expect(names).to eq(['Map/groupBy.js strict', 'Map/groupBy.js sloppy'])
  end

  it 'returns the lists it could not place' do
    spec = spec_of('Beta/test262-built-ins.json')

    expect(failures('Beta').place([spec]).keys).to eq(['round-trip/tests1.dat'])
  end

  it 'places a list whose name is the name of a spec reported as one directory on that directory' do
    spec = spec_of('Gamma/webidl2-syntax.json')
    failures('Gamma').place([spec])
    names = spec.root.descend('test/syntax/idl').failing_names

    expect(names).to eq(['idl/extended-attributes.webidl'])
  end
end
