#!/bin/sh
set -e

# Set default values for external_auth, local_auth, debug, cache_store, and logfile
EXTERNAL_AUTH_VALUE=""
LOCAL_SERVER_AUTH_VALUE=""
DEBUG_VALUE=""
CACHE_STORE_VALUE=""
LOG_FILE_PATH=""

# Validate that the config file exists
if [ ! -f /config/emailproxy.config ]; then
    echo "ERROR: Config file /config/emailproxy.config not found." >&2
    echo "Please mount a volume containing emailproxy.config to /config." >&2
    exit 1
fi

# Validate that emailproxy.py exists
if [ ! -f /app/emailproxy.py ]; then
    echo "ERROR: /app/emailproxy.py not found." >&2
    exit 1
fi

# Check if LOCAL_SERVER_AUTH environment variable is set to "true"
if [ "$LOCAL_SERVER_AUTH" = "true" ]; then
    LOCAL_SERVER_AUTH_VALUE="--local-server-auth"
else
    EXTERNAL_AUTH_VALUE="--external-auth"  # Default to --external-auth if not using local server auth
fi

# Check if DEBUG environment variable is set to "true"
if [ "$DEBUG" = "true" ]; then
    DEBUG_VALUE="--debug"
fi

# Check if CACHE_STORE environment variable is set
if [ -n "$CACHE_STORE" ]; then
    CACHE_STORE_VALUE="--cache-store $CACHE_STORE"
fi

# Check if LOGFILE environment variable is set to "true"
if [ "$LOGFILE" = "true" ]; then
    LOG_FILE_PATH="/config/emailproxy.log"
else
    LOG_FILE_PATH="/app/emailproxy.log"
fi

# Execute the Python script with arguments
python emailproxy.py --no-gui --log-file "$LOG_FILE_PATH" --config-file /config/emailproxy.config $CACHE_STORE_VALUE $DEBUG_VALUE $EXTERNAL_AUTH_VALUE $LOCAL_SERVER_AUTH_VALUE &
PROXY_PID=$!

# Wait for the log file to be created, with a timeout
TIMEOUT=30
ELAPSED=0
while [ ! -f "$LOG_FILE_PATH" ]; do
    # Check if the proxy process is still running
    if ! kill -0 "$PROXY_PID" 2>/dev/null; then
        echo "ERROR: emailproxy.py exited prematurely." >&2
        wait "$PROXY_PID"
        EXIT_CODE=$?
        echo "ERROR: Process exited with code $EXIT_CODE." >&2
        exit $EXIT_CODE
    fi

    if [ "$ELAPSED" -ge "$TIMEOUT" ]; then
        echo "ERROR: Timed out waiting for log file $LOG_FILE_PATH to be created after ${TIMEOUT}s." >&2
        kill "$PROXY_PID" 2>/dev/null || true
        exit 1
    fi

    sleep 1
    ELAPSED=$((ELAPSED + 1))
done

# Stream the log file to Docker logs, but exit if the proxy dies
tail -f "$LOG_FILE_PATH" &
TAIL_PID=$!

# Wait for the proxy process to exit and propagate its exit code
wait "$PROXY_PID"
EXIT_CODE=$?

# Stop tailing
kill "$TAIL_PID" 2>/dev/null || true

if [ "$EXIT_CODE" -ne 0 ]; then
    echo "ERROR: emailproxy.py exited with code $EXIT_CODE." >&2
fi

exit $EXIT_CODE
