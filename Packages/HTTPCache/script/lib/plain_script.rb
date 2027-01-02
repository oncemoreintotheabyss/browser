# frozen_string_literal: true

# Turns a JavaScript module, and the modules it imports, into one plain script, which a
# JavaScriptCore context can run: JavaScriptCore's framework cannot load modules. Each module
# becomes a function that returns its exports. It knows only the import and export forms
# cache-tests' server uses, and stops at any other.
class PlainScript
  IMPORT = %r{\Aimport (\{.+\}) from '(\.[\w./-]+)'\z}
  EXPORT = /\Aexport (default )?((?:function|const) (\w+)\b.*)\z/

  def initialize(root:)
    @root = root
    @modules = {}
  end

  def add(path)
    return if @modules.key?(path)

    names = []
    lines = File.readlines(File.join(@root, path), chomp: true).map { plain_line(it, path:, names:) }
    @modules[path] = <<~MODULE
      modules['#{path}'] = (() => {
      #{lines.join("\n")}
      return { #{names.join(', ')} }
      })()
    MODULE
  end

  def to_s = ["'use strict'\n\nconst modules = {}\n", *@modules.values].join("\n")

  private

  def plain_line(line, path:, names:)
    case line
    when IMPORT then plain_import(Regexp.last_match(1), from: Regexp.last_match(2), path:)
    when EXPORT
      names << Regexp.last_match(3)
      Regexp.last_match(2)
    when /\A(?:import|export)\b/ then abort "#{path}: cannot make a plain script of: #{line}"
    else line
    end
  end

  # The imported module goes first, so that its exports are there.
  def plain_import(names, from:, path:)
    imported = File.join(File.dirname(path), from)
    imported = File.expand_path(imported, '/').delete_prefix('/')
    add(imported)
    "const #{names} = modules['#{imported}']"
  end
end
