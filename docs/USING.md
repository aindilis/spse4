# Using SPSE4

A short guide to SPSE4's model and its browser client.  Installation is
in `INSTALL.txt`; the command's options are in `man spse4-server`.
Parts still being built (a help key, a print view, edges across
microtheories) are left out until they exist.

## Microtheories

All tasks live in a **microtheory**: a named context such as
`coding2_setup` or `efs_roadmap`.  One microtheory per project or
area works well.

Microtheories can **specialize** others (`mt_specialize(Sub, Super)`),
like Cyc's genlMt, so related projects can sit under a parent such as
`household_it`.  A parent can have no tasks of its own and serve only
to group its children.

## Tasks

A task is an id (an atom such as `hw_check`) with properties.  The ones
SPSE4 knows:

| Property      | Meaning |
|---------------|---------|
| `has_nl`      | The task's text, a string ("Wipe the whole drive"). |
| `status`      | `open`, `in_progress`, `completed`, `cancelled`, `deleted`, `skipped`, `obsoleted`, `rejected`, `showstopper`, `ridiculous`, `habitual` |
| `task_kind`   | `primitive`, `compound`, `recurring`, `ongoing`, `milestone` |
| `duration`    | How long the task itself takes (below). |
| `earliest_start`, `latest_finish` | Time bounds, as epoch seconds or date terms. |
| `description` | Longer text. |

Any other key is allowed and stored as given; for example the seed
files use `lead = andrew` for who does a step.

## Edges

Edges link two tasks in the same microtheory.  The kind that drives
scheduling is **`depends`**: `edge_assert(Mt, A, depends, B, [])` means
A can't start until B is done.  Other kinds (`provides`, `eases`,
`supports`, `attacks`, `subsumes`, and more) are stored and drawn but
not yet used by the scheduler.

Edges can't yet cross microtheories.  Where one plan waits on another,
a **gate** task (`task_kind = milestone`, zero duration) stands in: its
text names what it waits for, and you mark it completed when that is
done.

## Durations

A task's duration is **its own work only**.  It never includes its
dependencies; waiting for those is what the scheduler works out.

Accepted forms: `seconds(N)`, `minutes(N)`, `hours(N)`, `days(N)`,
`weeks(N)`, `fixed(Seconds)`, `range(Lo, Hi)` (the scheduler uses Hi),
`effort(N)`, a plain number of seconds, and
`distribution(pert, [O, M, P])`.

The last is a **PERT** three-point estimate in seconds: optimistic, most
likely, pessimistic.  The scheduler uses its mean, `(O + 4M + P) / 6`.
A task with no duration counts as zero.

**Finished tasks count zero.**  Once a task is `completed`, `cancelled`,
`skipped`, `obsoleted`, `rejected` or `deleted`, it adds no time, and
the critical path passes it by.  The schedule always describes the work
that is left.

## Goals and the critical path

The **critical path** to a goal task is the chain of unfinished
`depends` predecessors with the largest total duration.

- Its total is the least time the goal can take, even if everything
  else goes well.
- A delay on any task on it delays the goal.
- Tasks off it have slack: they can slip, or be done when convenient,
  without moving the goal.

To see it in the browser: click the goal task, choose **Set as goal** in
the side panel, and leave the **critical path** chip ticked.  The view
narrows to tasks connected to the goal, the path turns purple, and the
status bar says how many tasks are on it.

Three limits to keep in mind:

1. It assumes parallel branches can run at the same time.  If one
   person does everything, total work matters too.
2. Waiting is not work: gates count as zero, though the wait behind
   them (an order, a delivery, someone's decision) can be days.
3. It uses PERT means.  A task with a wide spread can become the
   bottleneck when things go wrong.

## The browser client

| Key | Action |
|-----|--------|
| `n` | New task |
| `e` | New edge |
| `r` | Refresh |
| `f` | Centre on the selected task |
| `l` | Full task text in the boxes, or ids (also the **full text** chip) |
| `Esc` | Clear selection and goal, or close a dialog |

Keys work when you aren't typing in a form field.  Hover over a task for
its details; click it for the side panel, where its status can be
changed.  The **full text** choice is remembered by the browser.

The login link printed at startup contains the password.  Keep it out
of chats, documents and screenshots; for a screenshot, use a tool that
captures the page without the address bar.

## Printing from the command line

`spse4-show` prints microtheories without the server or a password. It
only reads.

```
spse4-show --mysql=spse4                       # list microtheories
spse4-show --mysql=spse4 data_diode            # Prolog terms (default)
spse4-show --mysql=spse4 data_diode --format=text --status=open,in_progress --ready
spse4-show --mysql=spse4 efs_roadmap --goal=release --format=json
spse4-show --load=my_seed.pl my_mt             # from a seed file instead
```

The default output is one term per line, shaped like the calls that
create the data (`task(Mt, Id, [Key=Value, ...])` as for `task_create/3`,
`edge(Mt, From, Kind, To, Props)` as for `edge_assert/5`), so it can be
read back with `read_term/2`. `--format=facts` prints the stored
`ist(Mt, Fact)` facts instead. See `man spse4-show`.

## Seed files

A seed file is Prolog source that defines `spse4_seed/0`.  Load it with:

    spse4-server --mysql=spse4 --load=FILE

Write seeds so that they create each microtheory, task and edge only
if it is missing (`mt_exists/1`, `task_exists/2`, `edge/4`).  Such a
seed is safe to load again: it fills in anything new and never
overwrites changes made in the browser.  The bundled example is
`/usr/share/spse4/pack-spse4-server/examples/smoke_seed.pl`.

Load one seed file per run if each defines its own `spse4_seed/0`.

## Storage and accounts

By default everything is in memory and lost on exit.  With
`--mysql=DSN` it is kept in MariaDB/MySQL through prolog-mysql-store;
`INSTALL.txt` sets this up.

Without a users file the server makes one account, `me`, with a new
password each run.  For fixed accounts with per-microtheory read and
write lists, see `~/.config/spse4/users.pl` in `man spse4-server`.
