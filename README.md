# Linux Process Cleanup Tool

Shell scripts for finding and terminating stuck, zombie, or resource-hogging processes on Linux systems.

## Description

Collection of utilities to identify and clean up problematic processes, free system resources, and maintain system health.

## Prerequisites

- Linux system
- Bash 4.0+
- sudo access (for some operations)

## Installation

```bash
# Make scripts executable
chmod +x *.sh

# Optional: Add to PATH
sudo cp *.sh /usr/local/bin/
```

## Scripts

### cleanup_processes.sh
Main cleanup script with interactive menu.

```bash
./cleanup_processes.sh
```

### find_zombies.sh
Find and clean zombie processes.

```bash
./find_zombies.sh

# Kill parent processes of zombies
./find_zombies.sh --kill
```

### kill_by_name.sh
Kill processes by name pattern.

```bash
./kill_by_name.sh firefox
./kill_by_name.sh chrome --force
```

### kill_high_cpu.sh
Kill processes using excessive CPU.

```bash
# Kill processes using > 90% CPU
./kill_high_cpu.sh 90

# List only (don't kill)
./kill_high_cpu.sh 90 --dry-run
```

### kill_high_mem.sh
Kill processes using excessive memory.

```bash
# Kill processes using > 80% memory
./kill_high_mem.sh 80
```

## Features

### Process Identification

```bash
# Find zombie processes
ps aux | awk '$8=="Z" {print}'

# Find processes by name
pgrep -af process_name

# Find high CPU processes
ps aux --sort=-%cpu | head -10

# Find high memory processes
ps aux --sort=-%mem | head -10
```

### Safe Termination

The scripts use graceful termination:
1. Send SIGTERM (allow cleanup)
2. Wait 5 seconds
3. Send SIGKILL (force kill) if still running

```bash
# Graceful kill
kill -15 PID
sleep 5
kill -9 PID 2>/dev/null
```

## Usage Examples

### Clean Zombie Processes

```bash
# Find zombies
./find_zombies.sh

# Output:
# PID: 1234 (defunct)
# Parent PID: 1233 (parent_process)
```

### Kill Stuck Browser

```bash
# Kill all Chrome processes
./kill_by_name.sh chrome

# Kill Firefox with force
./kill_by_name.sh firefox --force
```

### Free Memory

```bash
# Kill top memory consumer
./kill_high_mem.sh 50

# Kill all processes using > 1GB
./kill_by_mem_threshold.sh 1024
```

### Scheduled Cleanup

```bash
# Add to crontab
# Run cleanup every hour
0 * * * * /path/to/cleanup_processes.sh --auto

# Kill high CPU processes at night
0 2 * * * /path/to/kill_high_cpu.sh 80
```

## Configuration

### config.sh

Create configuration file:
```bash
# config.sh
CPU_THRESHOLD=90
MEM_THRESHOLD=80
WAIT_TIME=5
AUTO_KILL=false
EXCLUDE_PROCESSES="systemd init"
```

Load configuration:
```bash
source config.sh
./cleanup_processes.sh
```

## Advanced Features

### Interactive Mode

```bash
./cleanup_processes.sh --interactive
```

Menu:
```
1) Find Zombie Processes
2) Kill High CPU Processes
3) Kill High Memory Processes
4) Kill by Name
5) List All Processes
6) Quit
```

### Whitelist/Blacklist

```bash
# Exclude system processes
EXCLUDE="systemd|init|kernel"
ps aux | grep -vE "$EXCLUDE"

# Only target specific users
ps -u username
```

### Logging

```bash
# Enable logging
./cleanup_processes.sh --log /var/log/process-cleanup.log

# View cleanup history
tail -f /var/log/process-cleanup.log
```

## Safety Features

### Confirmation Prompt

```bash
# Ask before killing
read -p "Kill process $PID? (y/n) " answer
if [ "$answer" = "y" ]; then
    kill $PID
fi
```

### Dry Run Mode

```bash
# Show what would be killed without actually killing
./cleanup_processes.sh --dry-run
```

### Protected Processes

Never kill:
- PID 1 (init/systemd)
- Kernel threads
- Own shell
- Essential system services

## Troubleshooting

### Permission Denied

```bash
# Some processes require sudo
sudo ./kill_by_name.sh process_name
```

### Process Respawns

```bash
# Find parent process
ps -o ppid= -p PID

# Disable service
sudo systemctl stop service_name
sudo systemctl disable service_name
```

### Zombie Won't Die

```bash
# Kill parent process
PPID=$(ps -o ppid= -p ZOMBIE_PID)
kill $PPID
```

## Best Practices

- Always check what will be killed first (dry-run)
- Use SIGTERM before SIGKILL
- Exclude critical system processes
- Keep logs of all kills
- Test in non-production first

## Common Use Cases

### Development

```bash
# Kill all Python processes
./kill_by_name.sh python

# Kill all Node processes
./kill_by_name.sh node
```

### System Maintenance

```bash
# Weekly cleanup of orphaned processes
0 3 * * 0 /usr/local/bin/cleanup_processes.sh --auto
```

### Emergency Recovery

```bash
# System unresponsive, kill top CPU user
./kill_high_cpu.sh 1 --force
```

## Monitoring Integration

### Send Alerts

```bash
#!/bin/bash
# Monitor and alert

CPU_USAGE=$(ps aux --sort=-%cpu | head -2 | tail -1 | awk '{print $3}')
if (( $(echo "$CPU_USAGE > 90" | bc -l) )); then
    echo "High CPU detected: $CPU_USAGE%" | mail -s "Alert" admin@example.com
    ./kill_high_cpu.sh 90
fi
```

### Metrics Collection

```bash
# Log process count
echo "$(date): $(ps aux | wc -l) processes" >> /var/log/process-count.log
```

## Alternatives

For more advanced process management:
- `htop` - Interactive process viewer
- `systemd` - Service management
- `supervisor` - Process control system
- `monit` - Process monitoring and restart

## Resources

- [Linux Process Management](https://www.kernel.org/doc/html/latest/admin-guide/process-management.html)
- [ps Command Manual](https://man7.org/linux/man-pages/man1/ps.1.html)
- [kill Command Manual](https://man7.org/linux/man-pages/man1/kill.1.html)

## License

Personal project - Private use

---

**Warning**: Use with caution. Killing the wrong process can cause system instability.
