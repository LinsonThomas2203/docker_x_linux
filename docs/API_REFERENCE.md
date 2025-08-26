# 🔗 DataStack API Reference

Complete reference for the PostgREST API endpoints available in all environments.

## 📋 API Overview

The DataStack platform provides a RESTful API powered by PostgREST that automatically generates endpoints from your PostgreSQL database schema.

### Base URLs by Environment
- **Development**: http://localhost:3001
- **Staging**: http://localhost:3002  
- **Production**: http://localhost:3003 (or https://yourdomain.com/api/)

### Authentication
- **Development**: No authentication required
- **Staging**: Role-based access (api_user, anon)
- **Production**: Enhanced security with rate limiting

## 🎯 Core Endpoints

### Users API

#### GET /users
Get all users with optional filtering and pagination.

```bash
# Get all users
curl http://localhost:3001/users

# Filter by role
curl http://localhost:3001/users?role=eq.admin

# Select specific columns
curl http://localhost:3001/users?select=id,name,email

# Pagination
curl http://localhost:3001/users?limit=10&offset=20

# Sorting
curl http://localhost:3001/users?order=created_at.desc
```

**Response Example:**
```json
[
  {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "name": "John Doe",
    "email": "john@example.com",
    "role": "admin",
    "is_active": true,
    "created_at": "2024-01-15T10:30:00Z"
  }
]
```

### Products API

#### GET /products
Get all products with filtering capabilities.

```bash
# Get all products
curl http://localhost:3001/products

# Filter by category
curl http://localhost:3001/products?category=eq.Electronics

# Price range filtering
curl http://localhost:3001/products?price=gte.100&price=lte.500

# Search by name (case insensitive)
curl http://localhost:3001/products?name=ilike.*laptop*
```

### Orders API

#### GET /orders
Retrieve order information with comprehensive filtering.

```bash
# Get all orders
curl http://localhost:3001/orders

# Filter by status
curl http://localhost:3001/orders?status=eq.completed

# Get orders for specific user
curl http://localhost:3001/orders?user_id=eq.550e8400-e29b-41d4-a716-446655440000

# Date range filtering
curl http://localhost:3001/orders?order_date=gte.2024-01-01&order_date=lte.2024-12-31
```

## 📊 Analytics Endpoints

### GET /user_order_summary
Pre-built analytics view showing user statistics.

```bash
curl http://localhost:3001/user_order_summary
```

**Response Example:**
```json
[
  {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "name": "John Doe",
    "email": "john@example.com",
    "role": "admin",
    "total_orders": 15,
    "total_spent": 2499.85,
    "last_order_date": "2024-01-20T14:30:00Z"
  }
]
```

### GET /product_sales_summary
Product performance analytics.

```bash
curl http://localhost:3001/product_sales_summary
```

### GET /sales_summary (Staging/Production)
Daily sales aggregation data.

```bash
curl http://localhost:3002/sales_summary
```

## 🔧 Function Endpoints

### GET /rpc/health_check
System health check endpoint.

```bash
curl http://localhost:3001/rpc/health_check
```

**Response Example:**
```json
{
  "status": "healthy",
  "timestamp": "2024-01-20T15:30:00Z",
  "environment": "development",
  "database": "datastack_dev",
  "total_users": 156,
  "total_products": 89,
  "total_orders": 342
}
```

### GET /rpc/get_dashboard_stats (Staging/Production)
KPI dashboard data for monitoring.

```bash
curl http://localhost:3002/rpc/get_dashboard_stats
```

## 🔍 Query Parameters

### Filtering Operators
- `eq` - equals
- `neq` - not equals
- `gte` - greater than or equal
- `gt` - greater than
- `lte` - less than or equal
- `lt` - less than
- `like` - pattern matching (case sensitive)
- `ilike` - pattern matching (case insensitive)
- `in` - value in list
- `is` - checking for null/not null

### Examples
```bash
# Equals
?role=eq.admin

# Not equals
?status=neq.cancelled

# Greater than or equal
?price=gte.100

# Pattern matching
?name=ilike.*laptop*

# In list
?status=in.(pending,processing,shipped)

# Null check
?notes=is.null
```

### Pagination
```bash
# Limit results
?limit=20

# Offset results
?offset=40

# Combination
?limit=10&offset=30
```

### Sorting
```bash
# Ascending (default)
?order=created_at

# Descending
?order=created_at.desc

# Multiple columns
?order=category.asc,price.desc
```

### Column Selection
```bash
# Specific columns
?select=id,name,price

# All columns (default)
?select=*

# Exclude columns
?select=*&select=!password_hash
```

## 🔐 Security & Rate Limiting

### Development Environment
- No authentication required
- No rate limiting
- Full access to all endpoints

### Staging Environment
- Basic role-based security
- Moderate rate limiting
- Access logging enabled

### Production Environment
- Enhanced security with JWT verification
- Strict rate limiting: 10 requests/second per IP
- Comprehensive audit logging
- Network access restrictions

## 📈 Response Formats

### Success Response
```json
[
  {
    "id": "uuid",
    "field": "value"
  }
]
```

### Error Response
```json
{
  "code": "PGRST116",
  "details": "The result contains 0 rows",
  "hint": null,
  "message": "JSON object requested, multiple (or no) rows returned"
}
```

### Empty Response
```json
[]
```

## 🧪 Testing Examples

### Development Testing
```bash
# Test basic connectivity
curl -I http://localhost:3001/

# Test user endpoint
curl http://localhost:3001/users?limit=5

# Test health check
curl http://localhost:3001/rpc/health_check

# Test with filtering
curl http://localhost:3001/products?category=eq.Electronics&limit=3
```

### Staging Testing
```bash
# Test with monitoring
curl http://localhost:3002/users
curl http://localhost:9091/metrics  # Check Prometheus metrics

# Performance testing
time curl http://localhost:3002/user_order_summary
```

### Production Testing
```bash
# Test through nginx (if configured)
curl https://yourdomain.com/api/health_check

# Test rate limiting
for i in {1..15}; do curl https://yourdomain.com/api/users; done
```

## 🔧 Advanced Usage

### Bulk Operations
```bash
# Insert multiple records (POST)
curl -X POST http://localhost:3001/users \
  -H "Content-Type: application/json" \
  -d '[{"name":"User1","email":"user1@test.com"},{"name":"User2","email":"user2@test.com"}]'

# Update records (PATCH)
curl -X PATCH http://localhost:3001/users?id=eq.uuid-here \
  -H "Content-Type: application/json" \
  -d '{"is_active":false}'
```

### Complex Queries
```bash
# Join-like queries using views
curl http://localhost:3001/user_order_summary?total_orders=gte.5&order=total_spent.desc

# Aggregation queries
curl http://localhost:3001/orders?select=status,total_amount.sum()&group=status
```

## 📚 Integration Examples

### Python Integration
```python
import requests
import pandas as pd

# Fetch data
response = requests.get('http://localhost:3001/user_order_summary')
data = response.json()

# Convert to DataFrame
df = pd.DataFrame(data)
print(df.describe())
```

### JavaScript Integration
```javascript
// Fetch API
fetch('http://localhost:3001/products?category=eq.Electronics')
  .then(response => response.json())
  .then(data => console.log(data));

// With async/await
async function getUsers() {
  const response = await fetch('http://localhost:3001/users?limit=10');
  const users = await response.json();
  return users;
}
```

### cURL Automation
```bash
#!/bin/bash
# API health monitoring script

ENVIRONMENTS=("development:3001" "staging:3002" "production:3003")

for env in "${ENVIRONMENTS[@]}"; do
  name=${env%%:*}
  port=${env##*:}
  
  echo "Checking $name environment..."
  curl -s "http://localhost:$port/rpc/health_check" | jq .
done
```

## 🚨 Troubleshooting

### Common Issues

**Connection Refused**
```bash
# Check if PostgREST is running
docker ps | grep postgrest

# Check logs
docker logs postgrest_dev
```

**Authentication Errors**
```bash
# Verify database connection
curl http://localhost:3001/rpc/health_check

# Check PostgREST configuration
docker exec postgrest_dev env | grep PGRST
```

**Performance Issues**
```bash
# Check database performance
curl http://localhost:3001/rpc/health_check

# Monitor query execution
docker logs postgres_db_dev | grep "duration:"
```

### API Debugging
```bash
# Verbose curl output
curl -v http://localhost:3001/users

# Check response headers
curl -I http://localhost:3001/users

# Test with different formats
curl -H "Accept: application/vnd.pgrst.object+json" http://localhost:3001/users?limit=1
```

---

This API reference provides complete documentation for accessing your DataStack platform programmatically across all environments.