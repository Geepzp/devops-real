
#!/bin/bash

# Application configuration
APP_NAME="nginx"
APP_URL="http://localhost"
LOG_FILE="/var/log/self_healing.log"
MAX_RETRIES=3

# Prevent overlapping script executions
exec 9>/run/self_healing.lock
flock -n 9 || exit 0

# Function for logging events
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

# Function for checking application availability
check_application() {
    curl -fsS --max-time 10 "$APP_URL" > /dev/null 2>&1
}

# Check application health
if check_application; then

    log_message "HEALTHY: $APP_NAME is running normally."
    exit 0

else

    log_message "WARNING: $APP_NAME is unavailable."

    # Attempt application recovery
    #for i=1; i<=$MAX_RETRIES; i++; do
    for value in $MAX_RETRIES; do

        log_message "Recovery attempt $value of $MAX_RETRIES"

        # Restart application service
        if ! systemctl restart "$APP_NAME"; then
            log_message "ERROR: Service restart failed."
        fi

        # Allow application to initialize
        sleep 5

        # Verify application recovery
        if check_application; then

            log_message "SUCCESS: $APP_NAME has been restored."
            exit 0

        else

            log_message "ERROR: Recovery attempt $i failed."

        fi

    done

    log_message "CRITICAL: Unable to restore $APP_NAME."
    log_message "Manual intervention is required."

    # Return failure exit code
    exit 1

fi
