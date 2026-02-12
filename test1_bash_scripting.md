# DevOps Engineer — Code Test 1: Bash Scripting

## System Health Check Script

**Estimated Time:** 45 minutes
**Difficulty:** Entry-Level

---

## Scenario

Your team needs a simple system health check script that can be run manually or via cron to quickly assess the state of an **Ubuntu 24.04 LTS** server. Write a Bash script called `healthcheck.sh` that performs the checks described below and produces a summary report.

**Target Environment:** Ubuntu 24.04 LTS with `systemd`. All commands and service names should be Ubuntu-specific.

---

## Requirements

### 1. Disk Usage Check
- Report the usage percentage for each mounted filesystem (exclude `tmpfs` and `devtmpfs`).
- On Ubuntu, `df` supports the `--exclude-type` flag (GNU coreutils), e.g., `df --exclude-type=tmpfs`.
- Flag any filesystem that is **80% or higher** as `WARNING` and **95% or higher** as `CRITICAL`.

### 2. Memory Usage
- Report total, used, and available memory in human-readable format (MB or GB).
- On Ubuntu, the `free` command includes an `available` column (as opposed to just `free`) — use `available` for an accurate picture of usable memory.
- Flag if available memory is below **10%** of total.

### 3. Service Status Check
- Accept a list of service names as command-line arguments (e.g., `./healthcheck.sh nginx ssh docker`).
- For each service, report whether it is `active` or `inactive/failed` using `systemctl`.
- If no services are provided as arguments, default to checking: `ssh`, `cron`.

> **Note:** On Ubuntu, the OpenSSH service is named `ssh`, not `sshd` (which is the name used on RHEL/CentOS). Use Ubuntu service names.

### 4. Output Format
- Print a clear, readable report to stdout with section headers.
- Example output structure (you don't need to match this exactly):

```
========================================
  SYSTEM HEALTH CHECK - 2025-01-15 14:30
========================================

-- DISK USAGE --
/dev/sda1  /         45%  [OK]
/dev/sda2  /home     82%  [WARNING]

-- MEMORY --
Total: 16GB | Used: 12GB | Available: 4GB (25%)  [OK]

-- SERVICES --
ssh       active    [OK]
nginx     inactive  [FAIL]

========================================
Summary: 1 warning(s), 1 failure(s)
========================================
```

### 5. Exit Code
- Exit `0` if all checks pass.
- Exit `1` if any warnings or failures are found.

---

## Evaluation Criteria

| Criteria | Weight |
|---|---|
| Script runs without errors | 25% |
| Correct use of Bash fundamentals (variables, loops, conditionals, command substitution) | 25% |
| Accurate parsing of system commands (`df`, `free`, `systemctl`) | 20% |
| Clean, readable output | 15% |
| Proper use of exit codes and argument handling | 15% |

---

## Bonus (Optional)

- Add a `--quiet` flag that suppresses normal output and only prints warnings/failures.
- Log the output to `/var/log/healthcheck.log` with a timestamp in addition to printing to stdout.
- Add color coding to the terminal output (green for OK, yellow for WARNING, red for CRITICAL/FAIL).

---

## Submission

Submit your `healthcheck.sh` file. Ensure it:
- Has a proper shebang (`#!/bin/bash`)
- Is executable (`chmod +x healthcheck.sh`)
- Includes comments explaining your approach

Good luck!
