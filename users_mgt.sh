
#!/bin/bash

# Configuration
CSV_FILE="${1:-users.csv}"
LOG_FILE="/var/log/user_management.log"

# Check root privileges
if  [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

# Check if CSV file exists
if [ ! -f "$CSV_FILE" ]; then
    echo "ERROR: CSV file not found."
    exit 1
fi

# Function for logging activities
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_message "Starting automated user management."

# Read CSV file and skip header
while IFS=',' read -r username fullname group action; do

    # Remove Windows carriage returns
    action="${action%$'\r'}"

    # Skip empty lines
    [ -z "$username" ] && continue

    # Validate username
    if ! [[ "$username" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        log_message "ERROR: Invalid username: $username"
        continue
    fi

    case "$action" in

        create)

            # Check if user already exists
            if id "$username" &>/dev/null; then

                log_message "SKIPPED: User $username already exists."
                continue

            fi

            # Validate group name
            if ! [[ "$group" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
                log_message "ERROR: Invalid group: $group"
                continue
            fi

            # Create group if it does not exist
            if ! getent group "$group" >/dev/null; then

                if groupadd "$group"; then
                    log_message "CREATED: Group $group"
                else
                    log_message "ERROR: Could not create group $group"
                    continue
                fi

            fi

            # Create user account
            if useradd -m -s /bin/bash \
                -c "$fullname" -G "$group" "$username"; then

                log_message "CREATED: User $username in group $group"

            else

                log_message "ERROR: Failed to create $username"

            fi

            ;;

        disable|enable)

            # Check if user exists
            if ! id "$username" &>/dev/null; then

                log_message "ERROR: User $username does not exist."
                continue

            fi

            # Protect system and service accounts
            USER_UID=$(id -u "$username")

            if [ "$USER_UID" -lt 1000 ] || [ "$USER_UID" -ge 65534 ]; then
                log_message "DENIED: Protected account $username"
                continue
            fi

            # Disable or enable account
            if [ "$action" = "disable" ]; then

                if usermod -L -e 1970-01-02 "$username"; then

                    log_message "DISABLED: User $username"

                else

                    log_message "ERROR: Failed to disable $username"

                fi

            else

                if usermod -U -e "" "$username"; then

                    log_message "ENABLED: User $username"

                else

                    log_message "ERROR: Failed to enable $username"

                fi

            fi

            ;;

        *)

            log_message "ERROR: Invalid action '$action' for $username"

            ;;

    esac

done < <(tail -n +2 "$CSV_FILE")

log_message "User management process completed."
