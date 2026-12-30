# macOS Background Launcher

`run-background` starts a command and its child processes at macOS background priority. Use it for big archives, directory scans, and batch jobs that can yield resources while you keep working. It runs in the current terminal and returns the command’s exit status.

## Run a command

```sh
./run-background -- /usr/bin/du -sh ./project
./run-background --disk-intensive -- /usr/bin/tar -czf project.tar.gz ./project
./run-background --serialize -- ./scripts/batch-render.sh
```

The `--` separates launcher flags from the command. Use it when the first argument might look like a launcher option. Use `--serialize` on each job that should wait for the other opted-in jobs under the same home directory.

## How it works

<img src="docs/diagrams/background-command-flow.png" width="351" alt="The launcher picks a disk I/O policy, optionally acquires an exclusive lock, applies macOS task policy, and runs the command.">

[Editable diagram source](docs/diagrams/background-command-flow.mmd)

- All commands run through `/usr/sbin/taskpolicy -b`.
- `--disk-intensive` adds `-g throttle`. The launcher also selects this policy for recognized disk-heavy command names such as `du`, `find`, `rsync`, and `tar`. Use the flag explicitly when those tools run inside a script or pipeline.
- `--serialize` uses `/usr/bin/lockf` with a persistent lock file under `~/Library/Caches/local.mac-responsiveness/`. Jobs wait for the lock by default. The lock is released when the wrapped command ends, even though the file stays in place. Leave that file in place while jobs might be using it.

## Requirements and testing

Requires macOS with the system `/bin/sh`, `/usr/sbin/taskpolicy`, and `/usr/bin/lockf`. No administrator privileges are required. Serialization needs write access to the user's cache directory. Tested on macOS 27.3 on Apple Silicon using ordinary user privileges.

```sh
/bin/sh tests/smoke.sh
```

The test uses an isolated temporary home and small commands. It checks argument forwarding, exit codes, an explicit disk-intensive command, and two jobs sharing a lock. Scheduling and disk performance depend on the command and system load. See the [technical note](docs/technical-note.pdf) and its [LaTeX source](docs/technical-note.tex) for the design and test boundaries.
