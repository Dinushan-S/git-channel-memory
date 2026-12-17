<!-- channel-memory:start -->
## Channel memory
Memory lives in `knowledge/` (OKF: markdown files with a small header). Each session does one task in one channel.

- **Start:** read `knowledge/channels/<channel>.md`. Open other notes only when needed.
- **Find older notes:** `okf search "<words>" knowledge`, or `grep -ril "<words>" knowledge` if okf is missing.
- **Before finishing a task:**
  1. Create `knowledge/tasks/<YYYY-MM-DD-HHMM>-<short-name>.md` with header fields `type: Task`, `title`, `description`, `channel`. Body: what changed, why, what failed, and a link `[channel](../channels/<channel>.md)`. Under 30 lines.
  2. Update `knowledge/channels/<channel>.md`: rewrite Now, Next and Rules. Keep it under 60 lines by removing old items, not by adding more.
  3. Put decisions that matter to every channel in `knowledge/decisions/<name>.md` (`type: Decision`).
  4. Commit `knowledge/` and push.
- **New task or new topic:** tell the user to start a new session with `#<channel> <task>`.
- Never save passwords, keys or private customer data.
<!-- channel-memory:end -->
