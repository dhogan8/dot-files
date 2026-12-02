## Code review

- Verify each finding before you report it. Read the full code path, including
  overrides, middleware, and authorize hooks, not only the route definition.
- Report only findings in the commits on this branch. Mark other findings as
  "outside this diff".
- Mark each finding as "verified" (with how) or "not verified".
- Write review comments that are short and simple. Use one point per comment.

## Git workflow

- Make each review fix as an uncommitted change, one at a time. Stop so I can
  look at it in /diff.
- Make fixup commits only when I say to fold. After a human review, add new
  commits instead.

## Verification

- Check every fix before you call it done: run it, type-check it, or run its
  test.
- Do not add tabs, sections, or other content that I did not ask for. Ask
  first.

## Linear and drafts

- When I say "issue", search Linear, not the local repo.
- Put each draft (PR description, comment, reply) in a 4-backtick fenced block
  with the label "DRAFT".
