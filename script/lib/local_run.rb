# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'open3'

# Testing packages and apps on this Mac instead of on macOS CI runners, and
# saying so on GitHub with a commit status: what script/ci-local and
# script/backstop-main share.
module LocalRun
  # GitHub keeps this much of a commit status's description.
  DESCRIPTION_LIMIT = 140

  # How many local runs may build at once when this Mac does not say in
  # LOCAL_RUN_SLOTS (#1812, #3002).
  DEFAULT_SLOTS = 2

  module_function

  # How many local runs may build at once on this Mac: LOCAL_RUN_SLOTS, for a
  # Mac that can take more than a laptop, or DEFAULT_SLOTS.
  def slots(environment: ENV) = Integer(environment.fetch('LOCAL_RUN_SLOTS', DEFAULT_SLOTS))

  # The packages and the apps the changes since `base` affect in the checkout
  # at `directory`, as CI picks them (script/affected-packages); all of them
  # when `base` is nil.
  def affected(base, directory:)
    arguments = [base].compact
    packages = JSON.parse(capture('script/affected-packages', *arguments, directory:))
    apps = JSON.parse(capture('script/affected-packages', '--apps', *arguments, directory:))
    [packages, apps]
  end

  # Bootstraps and builds each package, then builds each app, as CI's package
  # and app jobs do, one after another, each failing when its build changed a
  # Package.resolved. The names of those that failed.
  def test(packages:, apps:, directory:)
    remove_embedded_bundles(directory:)
    failed_packages = packages.reject do |package|
      run('script/each-package', 'bootstrap', package, directory:) && run('script/cibuild', package, directory:)
    end
    failed_apps = apps.reject do |app|
      run("Apps/#{app}/script/cibuild", directory:) && run('script/check-resolved', directory:)
    end
    failed_packages + failed_apps
  end

  # Removes the copies of resource bundles that builds put inside test bundles
  # in the checkout at `directory`. A checkout reused across commits keeps a
  # stale copy that lacks resources added since, and the tests find that copy
  # first; the next build copies them afresh (#3073).
  def remove_embedded_bundles(directory:)
    pattern = File.join(directory, '{Packages,Apps}/*/.build/**/*.xctest/Contents/Resources/*.bundle')
    Dir.glob(pattern).each { FileUtils.remove_entry(it) }
  end

  # The one line a commit status shows: what passed or what failed, the Xcode
  # that built it, and the main it was merged with, when it was.
  def description(xcode:, packages:, apps:, failures:, merged_with: nil)
    text = if failures.any? then "#{xcode}: failed in #{failures.join(', ')}"
           elsif packages.empty? && apps.empty? then "#{xcode}: nothing affected"
           else "#{xcode}: #{count(packages, 'package')} and #{count(apps, 'app')} passed"
           end
    text += ", merged with main #{merged_with}" if merged_with
    text.length > DESCRIPTION_LIMIT ? "#{text[0, DESCRIPTION_LIMIT - 1]}…" : text
  end

  # A checkout of `sha` merged into `main` at `path`, made there the first
  # time and reused after, so that its build products stay. The checkout is
  # detached: the branch itself is never rewritten. The path, or nil when the
  # two do not merge cleanly.
  def merged_checkout(path, sha:, main:, directory:)
    if File.directory?(path)
      capture('git', 'checkout', '--quiet', '--force', '--detach', main, directory: path)
    else
      capture('git', 'worktree', 'add', '--quiet', '--detach', path, main, directory:)
    end
    _, status = Open3.capture2e('git', 'merge', '--quiet', '--no-edit', sha, chdir: path)
    return path if status.success?

    Open3.capture2e('git', 'merge', '--abort', chdir: path)
    nil
  end

  # Sets the commit status `context` of `sha` on GitHub.
  def post_status(sha, context:, state:, description:, directory:)
    capture('gh', 'api', "repos/{owner}/{repo}/statuses/#{sha}", '--silent',
            '-f', "state=#{state}", '-f', "context=#{context}", '-f', "description=#{description}",
            directory:)
  end

  # Runs the block holding one of the slots that keep these scripts' builds
  # from crowding this Mac: at most `slots` of them at a time. The block gets
  # the slot's number.
  def exclusively(directory:, &)
    common = capture('git', 'rev-parse', '--path-format=absolute', '--git-common-dir', directory:).chomp
    paths = Array.new(slots) { File.join(common, "local-run-#{it}.lock") }
    within_slot(paths, &)
  end

  # Runs the block holding one of the locks at `paths`, and tells the commands
  # it starts which, in LOCAL_RUN_SLOT. A run that such a command starts, a
  # package's script/cibuild under script/ci-local, say, runs in that slot
  # instead of waiting for a second one, which could never come.
  def within_slot(paths, &)
    return yield Integer(ENV.fetch('LOCAL_RUN_SLOT')) if ENV.key?('LOCAL_RUN_SLOT')

    holding_a_slot(paths) do |slot|
      ENV['LOCAL_RUN_SLOT'] = slot.to_s
      yield slot
    ensure
      ENV.delete('LOCAL_RUN_SLOT')
    end
  end

  # Runs the block holding a lock on one of the files at `paths`, checking
  # every `wait` seconds while all of them are held, and saying so once, and
  # gives it the index of the one it holds. The lock goes when the block ends,
  # or when the process does.
  def holding_a_slot(paths, wait: 5)
    files = paths.map { File.open(it, File::RDWR | File::CREAT) }
    said = false
    until (slot = files.index { it.flock(File::LOCK_EX | File::LOCK_NB) })
      puts "Waiting: all #{paths.length} build slots are busy with other builds on this Mac." unless said
      said = true
      sleep(wait)
    end
    yield slot
  ensure
    files&.each(&:close)
  end

  # The Xcode that `xcodebuild` runs, with its build number.
  def xcode_version(directory:)
    version, build = capture('xcodebuild', '-version', directory:).lines(chomp: true)
    "#{version} (#{build.delete_prefix('Build version ')})"
  end

  def count(names, noun) = "#{names.length} #{noun}#{'s' unless names.length == 1}"

  def run(*command, directory:)
    puts "==> #{command.join(' ')}"
    system(*command, chdir: directory)
  end

  def capture(*command, directory:)
    output, status = Open3.capture2(*command, chdir: directory)
    abort "failed: #{command.join(' ')}" unless status.success?

    output
  end
end
