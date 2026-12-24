# frozen_string_literal: true

require_relative '../script/lib/test_selection'

RSpec.describe TestSelection do
  let(:selection) { described_class.new(package: File.expand_path('fixtures/test_selection/Sample', __dir__)) }

  it 'runs a changed test suite' do
    expect(selection.filters(['Tests/SampleTests/TokenizerTests.swift'])).to eq(['^SampleTests\.TokenizerTests\b'])
  end

  it 'runs the suite named after a changed source file' do
    expect(selection.filters(['Sources/Sample/Parsing/Tokenizer.swift'])).to eq(['^SampleTests\.TokenizerTests\b'])
  end

  it 'reads an extension file as the type it extends' do
    changed = ['Sources/Sample/Parsing/Tokenizer+Comment.swift']
    expect(selection.filters(changed)).to eq(['^SampleTests\.TokenizerTests\b'])
  end

  it 'runs the unit target for a source file with no suite of its name' do
    expect(selection.filters(['Sources/Sample/Unpaired.swift'])).to eq(['^SampleTests\.'])
  end

  it 'runs the whole target of a changed test helper' do
    expect(selection.filters(['Tests/SampleTests/Support/Fixtures.swift'])).to eq(['^SampleTests\.'])
  end

  it 'runs a changed conformance suite' do
    changed = ['Tests/SampleConformanceTests/SuiteConformanceTests.swift']
    expect(selection.filters(changed)).to eq(['^SampleConformanceTests\.SuiteConformanceTests\b'])
  end

  it 'runs the unit target for any other changed file' do
    expect(selection.filters(['Tests/Fixtures/page.html', 'Package.swift'])).to eq(['^SampleTests\.'])
  end

  it 'drops the suites of a target it runs whole' do
    changed = ['Tests/SampleTests/TokenizerTests.swift', 'Sources/Sample/Unpaired.swift']
    expect(selection.filters(changed)).to eq(['^SampleTests\.'])
  end

  it 'runs nothing when nothing changed' do
    expect(selection.filters([])).to be_empty
  end
end
