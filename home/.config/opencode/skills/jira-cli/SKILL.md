---
name: jira-cli
description: Read and write Jira Cloud work items with the `jira` CLI (ankitpokhrel/jira-cli). Use whenever you view, search, create or edit Jira work items, set sprints, or need collapsible expand blocks in a description.
---

# Jira CLI

`jira` is installed and authenticated. Its config (`~/.config/.jira/.config.yml`, or `$JIRA_CONFIG_FILE`) sets the server, login, default project and board; the API token is in `$JIRA_API_TOKEN`. Flags: `jira <command> <subcommand> --help`.

## Read

- One work item: `jira issue view ED-123 --plain --comments 5`. Plain output flattens the formatting and prints each link twice (text, then URL); the description itself is fine.
- Fields that plain output omits, such as the parent epic: `jira issue view ED-123 --raw | jq -r '.fields.parent.key // empty'`.
- Structure of a description (headings, tables, expand blocks): `uv run python3 scripts/adf.py show ED-123`, from this skill's folder.
- Search: `jira issue list -q '<JQL>' --plain --no-truncate --columns key,type,status,summary`. The offset in `--paginate <from>:<limit>` is ignored (jira-cli 1.7.0, 2026-12): page through JQL instead, e.g. `AND key < ED-700`.

## Write

- Description: pipe Markdown through stdin, `jira issue create -tTask -s"<Summary>" -yNormal -lBE --no-input < body.md` or `jira issue edit ED-123 --no-input < body.md`. `--body -` stores a literal `-`, and `--body` takes precedence over stdin.
- The Markdown converter mangles italics around quotes or brackets: `*"About [topic]"*` becomes literal `*` and `[**topic]`. Use plain quotes or `>` blockquotes.
- Keep the Markdown body in a file. To change the description, edit the file and rewrite the whole description; don't patch it in Jira.
- Collapsible section: Jira wiki markup such as `{expand}` is stored as literal text. Write the section as a `## <Title>` heading at the end of the Markdown body, then convert it: `uv run python3 scripts/adf.py wrap ED-123 "<Title>"`. It also puts a horizontal line before the block. Add `--dry-run` to preview.
- `jira issue edit … < body.md` replaces the whole description, expand block included: run `adf.py wrap` again after every description edit. An edit with no stdin keeps the description.
- Labels: `-l` appends on edit; `-l -<label>` removes one.
- Parent epic: `jira issue edit ED-123 -P ED-100 --no-input`. In ED, `-P` on `create` fails with a 400 on `customfield_13145`: create first, then set the parent.
- Sprint: find the ID with `jira sprint list -p ED --table --plain --state future,active --columns id,name,state`, then `jira sprint add <ID> ED-123`. Check it with `jira issue list -q 'key = ED-123 AND sprint = <ID>'`; `--raw` output may show the sprint field empty.

## Read-after-write

Every write is done when the work item read back matches what you meant to write: `jira issue view` for the content, `adf.py show` for the structure.
