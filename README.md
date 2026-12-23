# Linux Process Cleanup Tool

Bash script that finds zombie, old Node.js and blocked processes, and old lock files, then cleans them up.

## Prerequisites

- Linux with Bash 4.0+ and `ps` (procps)
- sudo only to act on processes of other users

## Usage

```bash
chmod +x cleanup-orphan-processes.sh
./cleanup-orphan-processes.sh
```

The script has no options and no dry-run mode.

## What the Script Does

| Step | Search | Action |
|------|--------|--------|
| 1 | Zombie processes | Sends SIGTERM to their **parent**, **without asking** (never to PID 1 or 2, nor to the shell that runs the script) |
| 2 | `node` processes older than 24 hours | Sends SIGTERM, then SIGKILL after 2 seconds, **without asking** |
| 3 | Blocked processes (state D) | Only lists them: they cannot be killed |
| 4 | `*.lock` files older than 24 hours in `/tmp` and `/var/tmp` | Lists them (10 at most) and asks before deleting them |

It ends with a summary and the list of the remaining `node` processes.

**Warning**: step 2 also stops the Node.js servers that you left running on purpose for more than a day.

## Look Before Running

```bash
# Zombies and their parents
ps -eo pid,ppid,stat,etime,cmd | awk 'NR == 1 || $3 ~ /^Z/'

# Node processes and their age
ps -eo pid,etime,args | awk '$3 ~ /(^|\/)node$/'
```

## License

MIT License - See LICENSE file for details.
