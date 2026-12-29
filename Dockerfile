FROM node:20-slim

# Install dependencies
RUN apt-get update && apt-get install -y \
    git \
    curl \
    vim \
    && rm -rf /var/lib/apt/lists/*

# Install Claude Code globally
RUN npm install -g @anthropic-ai/claude-code

# Create a working directory
WORKDIR /workspace

# Set up git config (you'll need to configure this)
RUN git config --global user.name "Jon Carl" && \
    git config --global user.email "grounded042@joncarl.com"

# Keep container running
CMD ["bash"]
