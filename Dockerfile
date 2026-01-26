# Hive - Aden Agent Framework
# Complete production-ready setup for building goal-driven, self-improving AI agents

FROM python:3.11-slim

LABEL maintainer="Aden Team <team@adenhq.com>"
LABEL description="Hive - AI Agent Framework with MCP tools and agent runtime"

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    curl \
    git \
    && rm -rf /var/lib/apt/lists/*

# Copy project files
COPY . .

# Install core framework
WORKDIR /app/core
RUN pip install --no-cache-dir -e .

# Install tools package
WORKDIR /app/tools
RUN pip install --no-cache-dir -e .

# Go back to app root
WORKDIR /app

# Upgrade OpenAI for litellm compatibility
RUN pip install --no-cache-dir --upgrade "openai>=1.0.0"

# Create non-root user for security
RUN useradd -m -u 1001 appuser && \
    mkdir -p /app/workspaces && \
    chown -R appuser:appuser /app

USER appuser

# Set Python environment variables
ENV PYTHONUNBUFFERED=1
ENV PYTHONPATH=/app/core:/app/exports
ENV HIVE_HOME=/app

# Declare volume for agent workspaces and data persistence
VOLUME ["/app/workspaces"]

# Expose MCP server port
EXPOSE 4001

# Health check - verify Python environment
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import framework; import aden_tools; print('✓ Hive ready')" || exit 1

# Default command - agent runtime
# Users can override this to run specific agents or MCP server
CMD ["python", "--version"]
