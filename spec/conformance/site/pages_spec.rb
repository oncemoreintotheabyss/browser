# frozen_string_literal: true

require 'tmpdir'
require_relative '../../../script/lib/conformance/site/catalog'
require_relative '../../../script/lib/conformance/site/pages'
require_relative '../../../script/lib/conformance/site/suite_sources'

RSpec.describe Conformance::Site::Pages do
  let(:folder) { Dir.mktmpdir }
  let(:site) { File.join(folder, 'spec') }

  before do
    fixtures = File.expand_path('../../fixtures/conformance-site', __dir__)
    repo = File.join(fixtures, 'repo')
    catalog = Conformance::Site::Catalog.load(results_folders: [File.join(fixtures, 'results')], root: repo)
    commit = { url: 'https://github.com/example/browser/commit/0123abcdef', label: '0123abc' }
    sources = Conformance::Site::SuiteSources.new(root: repo)
    described_class.new(catalog:, commit:, sources:, updated: '2026-12-10').write(folder)
  end

  after { FileUtils.remove_entry(folder) }

  def page(path) = File.read(File.join(site, path, 'index.html'))

  it 'writes a home page, a page per area, and a page per spec' do
    pages = Dir.glob('**/index.html', base: site)

    expect(pages).to include('index.html', 'networking/index.html', 'networking/wpt-fetch/index.html')
  end

  it 'writes its stylesheet' do
    expect(File).to exist(File.join(site, 'style.css'))
  end

  it 'gives each area a row linking to its page, with its passing and upstream counts' do
    expect(page('.')).to include('<a href="networking/">Networking</a>', '>7<', '>17<')
  end

  it 'puts the share passing before each bar, as a whole percent rounded down' do
    expect(page('.')).to include('<span class="percent">41%</span>', '<span class="percent">96%</span>')
  end

  it 'marks a finished spec with a check before its name' do
    expect(page('html')).to include('<td>✅ <a href="html5lib-tree/">html5lib tree</a>')
  end

  it 'marks a finished area with a check before its name on the home page' do
    expect(page('.')).to include('<td>✅ <a href="html/">HTML</a>', '<td><a href="networking/">Networking</a>')
  end

  it 'lists an area’s specs by the share of upstream passing, the most first' do
    css = page('css')

    expect(css.index('css small')).to be < css.index('css big')
  end

  it 'links each file to its upstream source' do
    revision = '81d7e265a21b36ca4e752e6359d2024d8fffba78'
    link = "https://github.com/web-platform-tests/wpt/blob/#{revision}/fetch/api/one.any.js"

    expect(page('networking/wpt-fetch')).to include("href=\"#{link}\"")
  end

  it 'lists each file’s failing tests by name' do
    expect(page('networking/wpt-fetch')).to include('<li>redirect follows a 301</li>')
  end

  it 'shows a folder that only has listed failures as 0% and all failing' do
    bar = '<span class="percent">0%</span><div class="bar"><span class="failing"'

    expect(page('javascript/test262-built-ins')).to include(bar)
  end

  it 'says which commit the results are from, with a link to it' do
    link = '<a href="https://github.com/example/browser/commit/0123abcdef">2026-12-10, commit 0123abc</a>'

    expect(page('.')).to include(link)
  end
end
