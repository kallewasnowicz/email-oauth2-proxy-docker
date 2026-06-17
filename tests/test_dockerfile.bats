#!/usr/bin/env bats

# Unit tests for Dockerfile structure and correctness.
# These tests validate the Dockerfile contents without requiring Docker to run.

setup() {
    export DOCKERFILE="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)/Dockerfile"
}

@test "Dockerfile exists" {
    [ -f "$DOCKERFILE" ]
}

@test "Dockerfile uses Python 3.11 Alpine base image" {
    grep -q "^FROM python:3.11-alpine" "$DOCKERFILE"
}

@test "Dockerfile sets working directory to /app" {
    grep -q "WORKDIR /app" "$DOCKERFILE"
}

@test "Dockerfile installs cryptography package" {
    grep -q "cryptography" "$DOCKERFILE"
}

@test "Dockerfile installs pyasyncore package" {
    grep -q "pyasyncore" "$DOCKERFILE"
}

@test "Dockerfile installs boto3 package" {
    grep -q "boto3" "$DOCKERFILE"
}

@test "Dockerfile installs prompt_toolkit package" {
    grep -q "prompt_toolkit" "$DOCKERFILE"
}

@test "Dockerfile installs google-auth package" {
    grep -q "google-auth" "$DOCKERFILE"
}

@test "Dockerfile installs requests package" {
    grep -q "requests" "$DOCKERFILE"
}

@test "Dockerfile copies emailproxy.py to /app/" {
    grep -q "COPY emailproxy.py /app/" "$DOCKERFILE"
}

@test "Dockerfile copies run_email_proxy.sh to /app/" {
    grep -q "COPY run_email_proxy.sh /app/" "$DOCKERFILE"
}

@test "Dockerfile makes shell script executable" {
    grep -q "chmod +x /app/run_email_proxy.sh" "$DOCKERFILE"
}

@test "Dockerfile CMD runs the shell script" {
    grep -q 'CMD.*run_email_proxy.sh' "$DOCKERFILE"
}

@test "Dockerfile uses pip with --no-cache-dir" {
    grep -q "\-\-no-cache-dir" "$DOCKERFILE"
}
