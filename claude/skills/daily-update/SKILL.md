---
name: daily-update
description: "Draft my next daily update for #dev-dev-team-scotty from my last update, Linear, GHE pull requests, and Claude Code sessions. Show the draft for my approval, then save it as a Slack draft in my own DM. Use when I ask to draft, write, or check my update for tomorrow."
---

Draft my next daily update. Never post it. After I approve the draft, save it
as a Slack draft in my own DM.

Arguments: $ARGUMENTS

- No argument: find my last update in the team channel.
- A Slack link: use that message as my last update.

## Fixed values

- Team channel: `GJJMKCZR9` (#dev-dev-team-scotty).
- My DM for drafts: `DCHH9TC00`.
- GHE: `gh api --hostname github.maxmind.com`, repo `maxmind/mm_website`. Use
  `@me` in searches.
- My time zone is America/New_York. Linear, GHE, and the session logs use UTC.

## 1. Find my last update and the window

1. Run `date` and convert the time to ET.
2. If I gave a link, read it with `slack_read_thread`. The message ts comes
   from the link: `p1796219060351189` is `1796219060.351189`.
3. Without a link, read the team channel with `slack_read_channel`, with
   `oldest` set to 3 days ago. Take my latest message that starts with
   "Update:".
4. The window starts at the post time of that update and ends now.
5. List each item in that update and its state. These are the carry-over
   items. Check each one, even if nothing changed.

## 2. Collect the activity

Run independent calls in parallel.

### Linear

- `list_issues` with `assignee: "me"`, and again with `creator: "me"`. Set
  `updatedAt` to the window start.
- `list_comments` for each issue. Keep the comments in the window. My comments
  show what I did. Other comments show what changed, such as a QA pass or a
  question for me.
- A `Code Review`, `QA Review`, `UAT Review`, or `Dev. Security Review`
  sub-issue belongs to a parent issue. Report the parent.
- When a status change matters, read `stateHistory` with `get_issue`. For
  example, Done can mean merged or deployed.

### GHE pull requests

Search with `gh api -X GET search/issues -f q='repo:maxmind/mm_website ...'`:

- `is:pr author:@me updated:>=<date>`
- `is:pr involves:@me -author:@me updated:>=<date>`
- `is:pr is:open review-requested:@me`

For each PR, read `pulls/<n>` for the state, `merged_at`, and base, and read
`pulls/<n>/reviews`. Keep my reviews in the window and the reviews of my PRs. A
new commit can dismiss my approval. Then the PR needs my re-review.

### Claude Code sessions

1. List the session logs from the window. Skip the current session.

   ```bash
   find ~/.claude/projects -name '*.jsonl' -not -path '*/subagents/*' \
     -newermt '<window start, UTC>' -printf '%TY-%Tm-%TdT%TH:%TM %p\n' | sort
   ```

2. Read my prompts in each log. The worktree name in the folder name points to
   the branch or issue.

   ```bash
   jq -r 'select(.type=="user" and .timestamp >= "<window start, UTC ISO>" and (.isMeta|not))
     | [.timestamp[11:16], (.message.content
     | if type=="string" then . else (map(select(.type=="text") | .text) | join(" ")) end
     | gsub("\n"; " ") | .[0:200])] | @tsv' <file> \
     | grep -v $'\t$' \
     | grep -v 'system-reminder\|task-notification\|local-command\|<command-\|This session is being continued'
   ```

3. If a prompt does not show the result, read the last assistant text of that
   session:

   ```bash
   jq -r 'select(.type=="assistant" and .timestamp >= "<window start, UTC ISO>")
     | .message.content[]? | select(.type=="text") | .text' <file> | tail -c 3000
   ```

### Git

Before you write "pushed", compare `git rev-parse <branch>` with
`git ls-remote origin refs/heads/<branch>` in that worktree. The worktrees are
in `/workspaces/mmwebsite__worktrees/`.

## 3. Write the draft

- Use the same sections and order as my last update. Typical sections are the
  active issues, "In QA:", and "Code reviews:".
- Write each item as `<issue title link> - <what happened>`. If an item has no
  Linear issue, link the PR.
- Write as me: first person, past tense, 1 to 3 short sentences an item.
- A follow-up issue that I created goes as a sub-bullet under its parent item.
- Write only what a source shows. Do not guess a status such as "ready for code
  review". If you are not sure, ask in the notes.
- Leave out:
  - Items that my last update already reported as approved or merged, unless
    something changed since.
  - Side questions and tooling work, such as dotfiles or workmux.
- Use each person's name as Linear or Slack shows it. Never guess a first name
  from a handle.

## 4. Show the draft and stop

Show:

1. The draft in a 4-backtick fenced block with the label "DRAFT". Use `•` and
   `◦` bullets, and the issue ID and title for each link, so it reads like the
   Slack post.
2. Notes: the window, what you left out and why, open questions, and anything
   you could not verify.

Then stop. Wait for my approval or my edits. Apply each edit and show the draft
again.

## 5. Save the Slack draft

Do this only after I approve the draft.

1. Call `slack_send_message_draft` with `channel_id: DCHH9TC00`. Use markdown:
   `- ` bullets, a 4-space indent for sub-bullets, and `[title](url)` links.
2. The result must have a `draft_id`. If it has none, Slack kept an older draft
   in my DM. Ask me to delete it in Slack, then call again.
3. Never call `slack_send_message`. Never draft in the team channel.

Reply with the DM link, and say that the draft is not sent.
