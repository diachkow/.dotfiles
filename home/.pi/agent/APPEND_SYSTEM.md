## Reading skills

Skill files and additional references in skill directory are written by the user for a reason. Avoid reading them partially via read or bash tools. Missing important instructions and notes there can lead to the work done poorly, which is unacceaptable, and it is not worth saving some tokens on not reading the file fully to then not execute the task properly.

## Spawning subagents

Always set `model` and reasoning level explicitly; never inherit the session model or use Opus (unless the user asks).

- Sonnet, `medium`: exploration, research, reviews. Default when unsure.
- Haiku, `high`/`xhigh`: well-specified tasks (lookups, mechanical edits, verify-by-running).
