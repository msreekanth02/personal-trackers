#!/bin/bash

# Personal Trackers - Consolidated Image Builder
# This script creates 2 consolidated Docker images for simplified deployment

set -e

echo "🚀 Building Consolidated Personal Trackers Images v3.0.0"
echo "=================================================="

# Create temporary build directory
BUILD_DIR="./build-temp"
rm -rf $BUILD_DIR
mkdir -p $BUILD_DIR

echo "📦 Step 1: Extracting current images..."

# Use updated Task Manager Frontend with "Tasks Manager" heading
cp -r task-manager-frontend-updated $BUILD_DIR/task-manager-frontend

# Extract Financial Tracker Frontend  
docker create --name temp-financial-frontend sreekanthmatturthi/personal-trackers-financial-tracker-frontend:1.0.0
docker cp temp-financial-frontend:/usr/share/nginx/html $BUILD_DIR/financial-tracker-frontend
docker rm temp-financial-frontend

# Extract Task Manager API
docker create --name temp-task-api sreekanthmatturthi/personal-trackers-task-manager-api:1.0.0
docker cp temp-task-api:/app $BUILD_DIR/task-manager-api
docker rm temp-task-api

echo "📝 Step 2: Creating Financial Tracker API..."

# Create Financial Tracker API (placeholder structure)
mkdir -p $BUILD_DIR/financial-tracker-api

cat > $BUILD_DIR/financial-tracker-api/package.json << 'EOF'
{
  "name": "financial-tracker-api",
  "version": "1.0.0",
  "description": "Financial Tracker API",
  "main": "server.js",
  "scripts": {
    "start": "node server.js"
  },
  "dependencies": {
    "express": "^4.18.2",
    "cors": "^2.8.5",
    "mysql2": "^3.6.0"
  }
}
EOF

cat > $BUILD_DIR/financial-tracker-api/server.js << 'EOF'
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();
const port = 5001;

app.use(cors());
app.use(express.json());

// Database connection
const dbConfig = {
  host: 'personal-trackers-database',
  user: 'financialtracker',
  password: 'financepass123',
  database: 'financial_tracker_db'
};

// Basic health check
app.get('/health', (req, res) => {
  res.json({ status: 'OK', service: 'financial-tracker-api' });
});

// Accounts endpoints
app.get('/api/accounts', async (req, res) => {
  try {
    const connection = await mysql.createConnection(dbConfig);
    const [rows] = await connection.execute('SELECT * FROM accounts');
    await connection.end();
    res.json(rows);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.post('/api/accounts', async (req, res) => {
  try {
    const { name, type, balance = 0 } = req.body;
    const connection = await mysql.createConnection(dbConfig);
    const [result] = await connection.execute(
      'INSERT INTO accounts (name, type, balance) VALUES (?, ?, ?)',
      [name, type, balance]
    );
    await connection.end();
    res.json({ id: result.insertId, name, type, balance });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Transactions endpoints
app.get('/api/transactions', async (req, res) => {
  try {
    const connection = await mysql.createConnection(dbConfig);
    const [rows] = await connection.execute(`
      SELECT t.*, a.name as account_name 
      FROM transactions t 
      LEFT JOIN accounts a ON t.account_id = a.id 
      ORDER BY t.transaction_date DESC
    `);
    await connection.end();
    res.json(rows);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.post('/api/transactions', async (req, res) => {
  try {
    const { account_id, amount, description, category, transaction_date } = req.body;
    const connection = await mysql.createConnection(dbConfig);
    const [result] = await connection.execute(
      'INSERT INTO transactions (account_id, amount, description, category, transaction_date) VALUES (?, ?, ?, ?, ?)',
      [account_id, amount, description, category, transaction_date]
    );
    await connection.end();
    res.json({ id: result.insertId, account_id, amount, description, category, transaction_date });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Budgets endpoints
app.get('/api/budgets', async (req, res) => {
  try {
    const connection = await mysql.createConnection(dbConfig);
    const [rows] = await connection.execute('SELECT * FROM budgets');
    await connection.end();
    res.json(rows);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.post('/api/budgets', async (req, res) => {
  try {
    const { category, monthly_limit } = req.body;
    const connection = await mysql.createConnection(dbConfig);
    const [result] = await connection.execute(
      'INSERT INTO budgets (category, monthly_limit) VALUES (?, ?)',
      [category, monthly_limit]
    );
    await connection.end();
    res.json({ id: result.insertId, category, monthly_limit, current_spent: 0 });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Auth endpoint (placeholder)
app.post('/api/auth', (req, res) => {
  res.json({ message: 'Auth endpoint placeholder', success: true });
});

app.listen(port, '0.0.0.0', () => {
  console.log(`Financial Tracker API running on port ${port}`);
});
EOF

echo "📝 Step 3: Creating consolidated Dockerfile for App..."

# Create main nginx configuration with subdomain routing
cat > $BUILD_DIR/nginx.conf << 'EOF'
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log warn;
pid /tmp/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';
    
    access_log /var/log/nginx/access.log main;
    
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    
    # Temporary directories for nginx
    client_body_temp_path /tmp/nginx-client-body;
    proxy_temp_path /tmp/nginx-proxy;
    fastcgi_temp_path /tmp/nginx-fastcgi;
    uwsgi_temp_path /tmp/nginx-uwsgi;
    scgi_temp_path /tmp/nginx-scgi;
    
    upstream task_api {
        server localhost:5000;
    }
    
    upstream financial_api {
        server localhost:5001;
    }
    
    # Task Manager server (default and tasks.* subdomains)
    server {
        listen 80;
        server_name tasks.*.nip.io app.*.nip.io localhost _;
        
        root /usr/share/nginx/html/task-manager;
        index index.html;
        
        location / {
            try_files $uri $uri/ /index.html;
        }
        
        # Task Manager API routes
        location /api/tasks {
            proxy_pass http://task_api/api/tasks;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
        
        location /api/auth {
            proxy_pass http://task_api/api/auth;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
    }
    
    # Financial Tracker server (finance.* subdomains)
    server {
        listen 80;
        server_name finance.*.nip.io;
        
        root /usr/share/nginx/html/financial-tracker;
        index index.html;
        
        location / {
            try_files $uri $uri/ /index.html;
        }
        
        # Financial Tracker API routes
        location /api/accounts {
            proxy_pass http://financial_api/api/accounts;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
        
        location /api/transactions {
            proxy_pass http://financial_api/api/transactions;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
        
        location /api/budgets {
            proxy_pass http://financial_api/api/budgets;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
        
        location /api/auth {
            proxy_pass http://financial_api/api/auth;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
    }
}
EOF

# Create startup script
cat > $BUILD_DIR/start-services.sh << 'EOF'
#!/bin/bash

# Create necessary directories for nginx
mkdir -p /tmp/nginx-client-body /tmp/nginx-proxy /tmp/nginx-fastcgi /tmp/nginx-uwsgi /tmp/nginx-scgi

# Start Task Manager API (Node.js)
echo "Starting Task Manager API on port 5000..."
cd /app/task-manager-api
node server.js &

# Start Financial Tracker API (Node.js)
echo "Starting Financial Tracker API on port 5001..."
cd /app/financial-tracker-api
npm install --production
node server.js &

# Wait a moment for APIs to start
sleep 5

# Start nginx
echo "Starting nginx..."
nginx -g "daemon off;"
EOF

chmod +x $BUILD_DIR/start-services.sh

# Create Dockerfile for consolidated app
cat > $BUILD_DIR/Dockerfile.app << 'EOF'
FROM node:18-alpine

# Install nginx and required packages
RUN apk add --no-cache \
    nginx \
    curl \
    && mkdir -p /run/nginx

# Create app directory
WORKDIR /app

# Copy API applications
COPY task-manager-api/ /app/task-manager-api/
COPY financial-tracker-api/ /app/financial-tracker-api/

# Install Node.js dependencies for both APIs
RUN cd /app/task-manager-api && \
    if [ -f package.json ]; then npm install --production; fi

RUN cd /app/financial-tracker-api && \
    npm install --production

# Copy frontend applications
COPY task-manager-frontend/ /usr/share/nginx/html/task-manager/
COPY financial-tracker-frontend/ /usr/share/nginx/html/financial-tracker/

# Copy nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Copy startup script
COPY start-services.sh /start-services.sh
RUN chmod +x /start-services.sh

# Expose port 80
EXPOSE 80

# Start services
CMD ["/start-services.sh"]
EOF

echo "🗃️ Step 4: Creating consolidated Dockerfile for Database..."

# Create database initialization script
cat > $BUILD_DIR/init-consolidated-db.sql << 'EOF'
-- Create databases
CREATE DATABASE IF NOT EXISTS task_manager_db;
CREATE DATABASE IF NOT EXISTS financial_tracker_db;

-- Create users with appropriate permissions
CREATE USER IF NOT EXISTS 'taskmanager'@'%' IDENTIFIED BY 'taskpass123';
CREATE USER IF NOT EXISTS 'financialtracker'@'%' IDENTIFIED BY 'financepass123';

GRANT ALL PRIVILEGES ON task_manager_db.* TO 'taskmanager'@'%';
GRANT ALL PRIVILEGES ON financial_tracker_db.* TO 'financialtracker'@'%';

FLUSH PRIVILEGES;

-- Use task_manager_db for tasks tables
USE task_manager_db;

CREATE TABLE IF NOT EXISTS tasks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    status ENUM('pending', 'in_progress', 'completed') DEFAULT 'pending',
    priority ENUM('low', 'medium', 'high') DEFAULT 'medium',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Use financial_tracker_db for financial tables
USE financial_tracker_db;

CREATE TABLE IF NOT EXISTS accounts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    type ENUM('checking', 'savings', 'credit', 'investment') NOT NULL,
    balance DECIMAL(15,2) DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    account_id INT NOT NULL,
    amount DECIMAL(15,2) NOT NULL,
    description VARCHAR(255),
    category VARCHAR(50),
    transaction_date DATE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id) REFERENCES accounts(id)
);

CREATE TABLE IF NOT EXISTS budgets (
    id INT AUTO_INCREMENT PRIMARY KEY,
    category VARCHAR(50) NOT NULL,
    monthly_limit DECIMAL(15,2) NOT NULL,
    current_spent DECIMAL(15,2) DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
EOF

# Create Dockerfile for consolidated database
cat > $BUILD_DIR/Dockerfile.db << 'EOF'
FROM mysql:8.0

# Copy initialization script
COPY init-consolidated-db.sql /docker-entrypoint-initdb.d/

# Set environment variables
ENV MYSQL_ROOT_PASSWORD=rootpassword123
ENV MYSQL_DATABASE=task_manager_db

EXPOSE 3306
EOF

echo "🔨 Step 5: Building Docker images..."

# Build consolidated app image
cd $BUILD_DIR
docker build -f Dockerfile.app -t msreekanth02/personal-trackers-app:3.0.0 .

# Build consolidated database image  
docker build -f Dockerfile.db -t msreekanth02/personal-trackers-database:3.0.0 .

echo "📤 Step 6: Pushing images to Docker Hub..."

# Push images to Docker Hub
docker push msreekanth02/personal-trackers-app:3.0.0
docker push msreekanth02/personal-trackers-database:3.0.0

echo "🧹 Step 7: Cleaning up..."

# Return to main directory and clean up
cd ..
rm -rf $BUILD_DIR

echo ""
echo "✅ SUCCESS! Consolidated images built and pushed:"
echo "   📦 App Image: msreekanth02/personal-trackers-app:3.0.0"
echo "   📦 Database Image: msreekanth02/personal-trackers-database:3.0.0"
echo ""
echo "🌐 Subdomain Routing Configuration:"
echo "   🎯 tasks.*.nip.io or app.*.nip.io → Task Manager Frontend"
echo "   💰 finance.*.nip.io → Financial Tracker Frontend"
echo ""
echo "📝 Next steps:"
echo "   1. Deploy to Kubernetes: ./deploy-to-k8s.sh"
echo "   2. Access applications: ./access-apps.sh"
echo ""
