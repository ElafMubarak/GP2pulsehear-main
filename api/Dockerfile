FROM python:3.10-slim
#عشان ما نحمل برامج معزولة هنا يجيبها
# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app.py .

# Create directory for temporary files
RUN mkdir -p /tmp/audio_files

# Expose port
EXPOSE 5000

# Run the application
CMD ["python", "app.py"]