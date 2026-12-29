# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

# Runs script/fetch-suite against a small repository made from
# spec/fixtures/fetch_suite, with a cache of its own. The name is one the
# organization has no fork of, so the script falls back to the given URL.
RSpec.describe 'script/fetch-suite', type: :task do
  let(:temporary) { Dir.mktmpdir }
  let(:cache) { File.join(temporary, 'cache') }
  let(:package) { File.join(temporary, 'package') }
  let(:upstream) { File.join(temporary, 'upstream') }
  let(:commit) { git('rev-parse', 'HEAD').chomp }

  before do
    FileUtils.mkdir_p(package)
    FileUtils.cp_r(File.expand_path('fixtures/fetch_suite', __dir__), upstream)
    git('init', '--quiet')
    git('config', 'uploadpack.allowFilter', 'true')
    git('add', '.')
    git('-c', 'user.name=Spec', '-c', 'user.email=spec@example.com', 'commit', '--quiet', '--message', 'Suite')
  end

  after { FileUtils.rm_rf(temporary) }

  def git(*)
    output, status = Open3.capture2e('git', *, chdir: upstream)
    raise output unless status.success?

    output
  end

  def fetch(*options, folders:)
    script = File.expand_path('../script/fetch-suite', __dir__)
    environment = { 'BROWSER_SUITE_CACHE' => cache }
    arguments = [*options, 'fetch-suite-spec', "file://#{upstream}", commit, *folders]

    Open3.capture2e(environment, script, *arguments, chdir: package)
  end

  def fetched
    suite = File.join(package, 'Suites', 'fetch-suite-spec')

    Dir.glob('**/*', base: File.realpath(suite)).select { File.file?(File.join(suite, it)) }.sort
  end

  def inode(path)
    File.stat(File.join(package, 'Suites', 'fetch-suite-spec', path)).ino
  end

  it 'fetches the files around a named folder too' do
    fetch(folders: %w[test/pages])

    expect(fetched).to eq(%w[library.js test/pages/one.html test/runner.js])
  end

  it 'fetches only the named folder with --only-folders' do
    fetch('--only-folders', folders: %w[test/pages])

    expect(fetched).to eq(%w[test/pages/one.html])
  end

  it 'adds a folder to those an earlier --only-folders fetched' do
    fetch('--only-folders', folders: %w[test/pages])
    fetch('--only-folders', folders: %w[test/more])

    expect(fetched).to eq(%w[test/more/two.html test/pages/one.html])
  end

  # Other runs may be reading the files an earlier fetch brought while a
  # later fetch adds folders, so those files must stay exactly where they are.
  it 'leaves the files an earlier fetch brought untouched when it adds a folder' do
    fetch(folders: %w[test/pages])
    before = inode('test/pages/one.html')
    fetch(folders: %w[test/more])

    expect(inode('test/pages/one.html')).to eq(before)
  end

  it 'leaves the files an earlier --only-folders fetch brought untouched when it adds a folder' do
    fetch('--only-folders', folders: %w[test/pages])
    before = inode('test/pages/one.html')
    fetch('--only-folders', folders: %w[test/more])

    expect(inode('test/pages/one.html')).to eq(before)
  end

  it 'keeps the folders an earlier fetch asked for when a later one asks for fewer' do
    fetch(folders: %w[test/pages test/more])
    fetch(folders: %w[test/pages])

    expect(fetched).to eq(%w[library.js test/more/two.html test/pages/one.html test/runner.js])
  end

  it 'refuses --only-folders without a folder' do
    output, = fetch('--only-folders', folders: [])

    expect(output).to include('usage:')
  end

  it 'refuses to fetch one suite both ways' do
    fetch('--only-folders', folders: %w[test/pages])
    output, = fetch(folders: %w[test/more])

    expect(output).to include('was fetched the other way')
  end

  it 'leaves the files as they were when it refuses' do
    fetch('--only-folders', folders: %w[test/pages])
    fetch(folders: %w[test/more])

    expect(fetched).to eq(%w[test/pages/one.html])
  end
end
