
#!/bin/bash

# Define resource thresholds
CPU_THRESHOLD=80
MEM_THRESHOLD=80
DISK_THRESHOLD=80

# Define log file
LOG_FILE="$HOME/server_health.log"

# Get current date and hostname
DATE=$(date '+%Y-%m-%d %H:%M:%S')
HOST=$(hostname)

# Get CPU utilization
CPU=$(top -bn2 -d 1 | grep "Cpu(s)" | tail -1 | awk '{printf "%.0f", 100 - $8}')

# Get memory utilization
MEM=$(free | awk '/Mem:/ {printf "%.0f", ($2-$7)/$2 * 100}')

# Get root disk utilization
DISK=$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')

# Get server uptime
UPTIME=$(uptime -p)

# Get system load
LOAD=$(uptime | awk -F 'load average:' '{print $2}')

# Generate health report
{
    echo "===================================="
    echo "SERVER HEALTH REPORT"
    echo "Date: $DATE"
    echo "Hostname: $HOST"
    echo "CPU Usage: $CPU%"
    echo "Memory Usage: $MEM%"
    echo "Disk Usage: $DISK%"
    echo "Uptime: $UPTIME"
    echo "Load Average: $LOAD"

    # Check CPU threshold
    if [ "$CPU" -ge "$CPU_THRESHOLD" ]; then
        echo "WARNING: High CPU utilization!"
    else
        echo "CPU Status: NORMAL"
    fi

    # Check memory threshold
    if [ "$MEM" -ge "$MEM_THRESHOLD" ]; then
        echo "WARNING: High memory utilization!"
    else
        echo "Memory Status: NORMAL"
    fi

    # Check disk threshold
    if [ "$DISK" -ge "$DISK_THRESHOLD" ]; then
        echo "WARNING: High disk utilization!"
    else
        echo "Disk Status: NORMAL"
    fi

    echo "===================================="
    echo ""

} | tee -a "$LOG_FILE"
