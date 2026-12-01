# Standards for this repository

These rules apply to every task.

## Boundaries (these override everything else)

- NOTHING is installed on the host. No packages, tools, libraries, language
  runtimes or global configuration, by any means. If you believe a host
  install is truly unavoidable, stop, explain why, and wait for my explicit approval of that specific
  install. Expect the answer to be no.
- Every change on the host happens inside this repository. Nothing is written
  outside this directory tree. An agent's own memory or global instruction
  file is the only possible exception, and only when I have agreed.

## Git

- A new repository starts with one commit on `main`, made by me: at least a
  README. Branch from it.
- Work on your feature branch. Commit to it often, in small steps, each with a
  clear message. You may push it.
- `main` changes only through a pull request that I review and merge. Never
  commit to, merge into, or push to `main`.
- Merging into any branch other than your feature branch needs my explicit
  approval, every time. Approval for one merge is not approval for the next.
- Never force-push, rewrite published history, or change git configuration.

## Before you start

For any task that creates or changes more than one file, reply first with your
plan and the files you will touch, in under 40 lines, followed by your
assumptions and your questions. Wait for approval.

## Quality

Follow current best practice for code quality, structure and security, and say
in the plan where you depart from it and why. Code a stranger can read, with
type hints and docstrings on anything public. No secrets in code, logs or
error messages, no `eval`, no shell built from user input. Add a dependency
only when it earns its place, and say why.
