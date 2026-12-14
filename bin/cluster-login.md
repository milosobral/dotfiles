# Cluster logins from a mila-code job

Set up 2026-11-27 (spoke cluster-logins). One command on your PC logs the
running `mila-code` job in to TamIA, Trillium and Trillium-GPU. You answer the
Duo pushes once, in your local terminal. From then on, every session, script
and agent in that job uses `ssh tamia` / `ssh trillium-gpu` without a prompt,
until the job ends (1-day limit) or a cluster drops the connection.

## Use

After a new mila-code job starts, on your PC:

    clusters            # 3 Duo pushes: TamIA, Trillium, Trillium-GPU (+ Mila's if no open `mila` connection)
    clusters --status   # report only, no prompt

If several `mila-code` jobs run, it uses the newest and lists the others. To
choose one, pass its node: `clusters cn-h002`.

From a terminal on the job's node itself, `cluster-login` does the same.
`cluster-login --status` never prompts, so agents can run it; it exits 0 only
when all three connections pass a command. To check a single cluster the way
the scripts do: `ssh -o BatchMode=yes tamia true`.

## How it works

- `~/.ssh/config` on Mila (backup of the old file: `~/.ssh/config.bak-2026-11-27`):
  - the Alliance hosts share one connection each (`ControlMaster auto`,
    `ControlPersist yes`, as Mila's and the Alliance's docs recommend for 2FA);
  - the socket is `~/.cache/ssh/<node>-<user>@<host>:22` (`%L` in
    `ControlPath`), so jobs on different nodes don't break each other's
    sockets on the shared home;
  - `ServerAliveInterval 60` closes a dead connection within about 3 minutes;
  - `trillium-gpu` has `ProxyJump trillium`, because port 22 of
    `trillium-gpu.alliancecan.ca` can't be reached from Mila's nodes.
- `~/.local/bin/cluster-login` (Mila) opens the missing connections one after
  the other: TamIA, then Trillium, then Trillium-GPU through Trillium. Then it
  prints a table from `ssh -O check` plus `ssh -o BatchMode=yes <host> true`.
  It starts Trillium-GPU's jump helper with `setsid`. Without it, the helper
  (a client of Trillium's connection) dies when the terminal session closes,
  and Trillium-GPU's connection dies with it. That happened in the first test.
- `clusters` (on your PC, copied from `~/hub-workflow/tools/clusters`) runs
  `squeue` on Mila to find the job's node, then
  `ssh -t -J mila <node> ~/.local/bin/cluster-login`. The connections live on
  the job's node and outlive the ssh session from the PC (tested 2026-11-27
  on cn-h002).

Nothing stores or answers the second factor; every login is a Duo push you
accept. Connections cannot live on a login node for the job's use: a
shared-connection socket works only on the machine that owns it, and it can't
be forwarded, because ssh passes file descriptors over it.

## When it fails

- `cluster-login --status` says "not connected": run `clusters` again from
  the PC. It only prompts for the missing ones.
- Scripts in `~/pretraining` (`snapshot.sh`, `fetch_results.py`) say "run: uv
  run cluv login X". `cluv login` uses the same connections, but `clusters`
  from your PC is the easier way.
- To undo: `cp ~/.ssh/config.bak-2026-11-27 ~/.ssh/config` and delete
  `~/.local/bin/cluster-login`.
