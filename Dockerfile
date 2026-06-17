# Use a Python image based on Alpine Linux
FROM python:3.11-alpine

# Set the working directory
WORKDIR /app

# Install core dependencies with pinned major versions
RUN pip install --no-cache-dir \
    "cryptography>=42,<44" \
    "pyasyncore>=1.0,<2" \
    "boto3>=1.34,<2" \
    "prompt_toolkit>=3.0,<4" \
    "google-auth>=2.29,<3" \
    "requests>=2.31,<3"

# Create a non-root user to run the application
RUN addgroup -S emailproxy && adduser -S emailproxy -G emailproxy

# Copy the Python script and shell script into the container
COPY emailproxy.py /app/
COPY run_email_proxy.sh /app/

# Make the shell script executable
RUN chmod +x /app/run_email_proxy.sh

# Ensure the non-root user can write to /config for logs and cache
RUN mkdir -p /config && chown emailproxy:emailproxy /config

USER emailproxy

# Run the shell script
CMD ["/bin/sh", "/app/run_email_proxy.sh"]
