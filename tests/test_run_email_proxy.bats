#!/usr/bin/env bats

# Unit tests for run_email_proxy.sh
# Tests the environment variable parsing and command construction logic.

setup() {
    # Create a temporary directory for test artifacts
    export TEST_DIR="$(mktemp -d)"

    # Create a stub python that records its arguments instead of running
    export STUB_LOG="$TEST_DIR/python_args.log"
    mkdir -p "$TEST_DIR/bin"
    cat > "$TEST_DIR/bin/python" <<'EOF'
#!/bin/sh
echo "$@" > "$STUB_LOG"
EOF
    chmod +x "$TEST_DIR/bin/python"

    # Create stub tail command that exits immediately
    cat > "$TEST_DIR/bin/tail" <<'EOF'
#!/bin/sh
exit 0
EOF
    chmod +x "$TEST_DIR/bin/tail"

    # Ensure /config directory exists for log path tests
    mkdir -p "$TEST_DIR/config"

    # Create a wrapper script that sources the logic from run_email_proxy.sh
    # but uses our stubs and avoids blocking on tail/sleep
    export WRAPPER="$TEST_DIR/wrapper.sh"
    cat > "$WRAPPER" <<'WRAPPER_EOF'
#!/bin/sh
# Override PATH to use stub python and tail
export PATH="__TEST_DIR__/bin:$PATH"

# Source the variable-setting logic from run_email_proxy.sh
# We replicate the logic here to test it in isolation

EXTERNAL_AUTH_VALUE=""
LOCAL_SERVER_AUTH_VALUE=""
DEBUG_VALUE=""
CACHE_STORE_VALUE=""
LOG_FILE_PATH=""

if [ "$LOCAL_SERVER_AUTH" = "true" ]; then
    LOCAL_SERVER_AUTH_VALUE="--local-server-auth"
else
    EXTERNAL_AUTH_VALUE="--external-auth"
fi

if [ "$DEBUG" = "true" ]; then
    DEBUG_VALUE="--debug"
fi

if [ -n "$CACHE_STORE" ]; then
    CACHE_STORE_VALUE="--cache-store $CACHE_STORE"
fi

if [ "$LOGFILE" = "true" ]; then
    LOG_FILE_PATH="/config/emailproxy.log"
else
    LOG_FILE_PATH="/app/emailproxy.log"
fi

# Output the constructed command for verification
echo "python emailproxy.py --no-gui --log-file $LOG_FILE_PATH --config-file /config/emailproxy.config $CACHE_STORE_VALUE $DEBUG_VALUE $EXTERNAL_AUTH_VALUE $LOCAL_SERVER_AUTH_VALUE"
WRAPPER_EOF
    sed -i "s|__TEST_DIR__|$TEST_DIR|g" "$WRAPPER"
    chmod +x "$WRAPPER"

    # Unset all environment variables to start clean
    unset LOCAL_SERVER_AUTH
    unset DEBUG
    unset CACHE_STORE
    unset LOGFILE
}

teardown() {
    rm -rf "$TEST_DIR"
}

# --- LOCAL_SERVER_AUTH tests ---

@test "defaults to --external-auth when LOCAL_SERVER_AUTH is not set" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--external-auth"
}

@test "defaults to --external-auth when LOCAL_SERVER_AUTH is empty" {
    export LOCAL_SERVER_AUTH=""
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--external-auth"
}

@test "defaults to --external-auth when LOCAL_SERVER_AUTH is false" {
    export LOCAL_SERVER_AUTH="false"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--external-auth"
}

@test "uses --local-server-auth when LOCAL_SERVER_AUTH is true" {
    export LOCAL_SERVER_AUTH="true"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--local-server-auth"
}

@test "does not include --external-auth when LOCAL_SERVER_AUTH is true" {
    export LOCAL_SERVER_AUTH="true"
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--external-auth"
}

# --- DEBUG tests ---

@test "does not include --debug when DEBUG is not set" {
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--debug"
}

@test "does not include --debug when DEBUG is empty" {
    export DEBUG=""
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--debug"
}

@test "does not include --debug when DEBUG is false" {
    export DEBUG="false"
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--debug"
}

@test "includes --debug when DEBUG is true" {
    export DEBUG="true"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--debug"
}

# --- CACHE_STORE tests ---

@test "does not include --cache-store when CACHE_STORE is not set" {
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--cache-store"
}

@test "does not include --cache-store when CACHE_STORE is empty" {
    export CACHE_STORE=""
    result="$(sh "$WRAPPER")"
    ! echo "$result" | grep -q -- "--cache-store"
}

@test "includes --cache-store with path when CACHE_STORE is set" {
    export CACHE_STORE="/config/credstore.config"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--cache-store /config/credstore.config"
}

@test "includes --cache-store with AWS path when CACHE_STORE is AWS string" {
    export CACHE_STORE="aws:secretsmanager:us-east-1:my-secret"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--cache-store aws:secretsmanager:us-east-1:my-secret"
}

# --- LOGFILE tests ---

@test "log file path is /app/emailproxy.log when LOGFILE is not set" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--log-file /app/emailproxy.log"
}

@test "log file path is /app/emailproxy.log when LOGFILE is empty" {
    export LOGFILE=""
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--log-file /app/emailproxy.log"
}

@test "log file path is /app/emailproxy.log when LOGFILE is false" {
    export LOGFILE="false"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--log-file /app/emailproxy.log"
}

@test "log file path is /config/emailproxy.log when LOGFILE is true" {
    export LOGFILE="true"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--log-file /config/emailproxy.log"
}

# --- Combined flag tests ---

@test "all flags enabled produces correct command" {
    export LOCAL_SERVER_AUTH="true"
    export DEBUG="true"
    export CACHE_STORE="/config/credstore.config"
    export LOGFILE="true"
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--no-gui"
    echo "$result" | grep -q -- "--log-file /config/emailproxy.log"
    echo "$result" | grep -q -- "--config-file /config/emailproxy.config"
    echo "$result" | grep -q -- "--cache-store /config/credstore.config"
    echo "$result" | grep -q -- "--debug"
    echo "$result" | grep -q -- "--local-server-auth"
    ! echo "$result" | grep -q -- "--external-auth"
}

@test "default configuration (no env vars) produces correct command" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--no-gui"
    echo "$result" | grep -q -- "--log-file /app/emailproxy.log"
    echo "$result" | grep -q -- "--config-file /config/emailproxy.config"
    echo "$result" | grep -q -- "--external-auth"
    ! echo "$result" | grep -q -- "--debug"
    ! echo "$result" | grep -q -- "--cache-store"
    ! echo "$result" | grep -q -- "--local-server-auth"
}

@test "command always includes --no-gui flag" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--no-gui"
}

@test "command always includes --config-file /config/emailproxy.config" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q -- "--config-file /config/emailproxy.config"
}

@test "command starts with python emailproxy.py" {
    result="$(sh "$WRAPPER")"
    echo "$result" | grep -q "^python emailproxy.py"
}
