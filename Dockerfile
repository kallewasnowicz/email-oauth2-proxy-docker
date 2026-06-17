# Use a Python image based on Alpine Linux
FROM python:3.11-alpine

# Set the working directory
WORKDIR /app


# Install core dependencies
RUN pip install --no-cache-dir \
    cryptography \
    pyasyncore \
    boto3 \
    prompt_toolkit \
    google-auth \
	requests

# Copy the Python script and shell script into the container
COPY emailproxy.py /app/
COPY run_email_proxy.sh /app/

# Make the shell script executable
RUN chmod +x /app/run_email_proxy.sh

# Healthcheck: verify the proxy process is running
HEALTHCHECK --interval=60s --timeout=5s --start-period=10s --retries=3 \
    CMD pgrep -f "emailproxy.py" > /dev/null || exit 1

# Run the shell script
CMD ["/bin/sh", "/app/run_email_proxy.sh"]
