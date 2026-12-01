---
name: principle-guard-the-context-window
description: "Apply when context is filling up: large outputs, long files, repeated reads, transcripts, or fan-out planning. Route bulk reading to helper agents and files, and keep reduced summaries in the main thread."
disable-model-invocation: true
---

# Guard the Context Window

Context overflow degrades reasoning, causes compaction artifacts, and stalls progress. The main thread holds decisions and summaries, not raw payloads.

- **Route bulk to helpers.** Wide reads, log and trace parsing, and long transcripts go to helper agents (with the `worker.md` first line), which return reduced findings: summary, entry points, citations.
- **Put long output in files.** Logs, test output, and evidence go to the run directory; pass the absolute path, not the content.
- **Read what you need.** Search first, then read the matching range of a file instead of the whole file, and do not re-read a file whose content you already hold.
- **Size phases and cap scope.** Limit the files a phase touches and the agents a fan-out starts; a phase that cannot fit is two phases.
- **Disk is the memory.** State that must survive (the plan, the LOOP file, the trail) lives on disk, so a compacted or dead session resumes from files, not from recall.
