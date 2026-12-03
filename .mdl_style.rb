# frozen_string_literal: true

# Markdown lint rules for every .md file in the repo.
all

# Prose is written one sentence or paragraph per line, however long.
exclude_rule 'MD013'

# Ordered lists are numbered 1. 2. 3., not 1. 1. 1.
rule 'MD029', style: :ordered
