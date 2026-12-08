# Journal

How this got built: one post per milestone or notable decision, oldest first by file name. Each post's file name starts with the UTC time it was written, so the folder lists in order and two pull requests never edit the same file. The posts split out of the single journal file that came before keep their day and their order; their times of day are placeholders.

The project is built mostly by AI agents (Claude), with the owner acting as product owner and architect and one Claude session acting as orchestrator: writing plans and briefs, launching agents, reading their reports, and closing issues. Each finished task's issue has a closing comment summarizing what landed; this journal is the thread between them. For where things stand now, read [the system map](../SYSTEM.md).

To add a post, run `script/journal-add "Title"` from anywhere in the repo, write the post under the heading in the file it prints, and commit it with the change it describes.
