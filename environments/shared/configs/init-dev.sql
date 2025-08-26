-- Development Database Initialization Script
-- Creates sample data for development environment

-- Create API schema
CREATE SCHEMA IF NOT EXISTS api;

-- Create roles
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'api_user') THEN
        CREATE ROLE api_user NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'anon') THEN
        CREATE ROLE anon NOLOGIN;
    END IF;
END
$$;

-- Grant permissions
GRANT USAGE ON SCHEMA api TO api_user, anon;
GRANT SELECT ON ALL TABLES IN SCHEMA api TO api_user, anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT SELECT ON TABLES TO api_user, anon;

-- Create sample tables in API schema
CREATE TABLE IF NOT EXISTS api.users (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    role VARCHAR(50) DEFAULT 'user',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS api.products (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    category VARCHAR(100),
    stock_quantity INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS api.orders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES api.users(id),
    total_amount DECIMAL(12,2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    order_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    shipped_at TIMESTAMP WITH TIME ZONE,
    notes TEXT
);

CREATE TABLE IF NOT EXISTS api.order_items (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    order_id UUID REFERENCES api.orders(id),
    product_id UUID REFERENCES api.products(id),
    quantity INTEGER NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_users_email ON api.users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON api.users(role);
CREATE INDEX IF NOT EXISTS idx_products_category ON api.products(category);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON api.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON api.orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_date ON api.orders(order_date);

-- Insert sample data
INSERT INTO api.users (name, email, role) VALUES
('John Doe', 'john@example.com', 'admin'),
('Jane Smith', 'jane@example.com', 'user'),
('Mike Johnson', 'mike@example.com', 'user'),
('Sarah Wilson', 'sarah@example.com', 'manager'),
('Dev User', 'dev@example.com', 'developer')
ON CONFLICT (email) DO NOTHING;

INSERT INTO api.products (name, description, price, category, stock_quantity) VALUES
('Laptop Pro', 'High-performance laptop for developers', 1299.99, 'Electronics', 50),
('Wireless Mouse', 'Ergonomic wireless mouse', 29.99, 'Accessories', 200),
('Mechanical Keyboard', 'RGB mechanical keyboard', 149.99, 'Accessories', 75),
('Monitor 4K', '32-inch 4K display', 599.99, 'Electronics', 30),
('Dev Book', 'Complete guide to software development', 39.99, 'Books', 100)
ON CONFLICT DO NOTHING;

-- Insert sample orders (using subqueries to get user IDs)
WITH user_data AS (
    SELECT id, email FROM api.users WHERE email IN ('john@example.com', 'jane@example.com', 'mike@example.com')
),
product_data AS (
    SELECT id, name, price FROM api.products WHERE name IN ('Laptop Pro', 'Wireless Mouse', 'Monitor 4K')
)
INSERT INTO api.orders (user_id, total_amount, status, order_date) 
SELECT 
    u.id,
    CASE 
        WHEN u.email = 'john@example.com' THEN 1899.98
        WHEN u.email = 'jane@example.com' THEN 179.98
        ELSE 599.99
    END,
    CASE 
        WHEN u.email = 'john@example.com' THEN 'completed'
        WHEN u.email = 'jane@example.com' THEN 'shipped'
        ELSE 'pending'
    END,
    NOW() - INTERVAL '1 day' * (RANDOM() * 30)::int
FROM user_data u
ON CONFLICT DO NOTHING;

-- Create analytics views
CREATE OR REPLACE VIEW api.user_order_summary AS
SELECT 
    u.id,
    u.name,
    u.email,
    u.role,
    COUNT(o.id) as total_orders,
    COALESCE(SUM(o.total_amount), 0) as total_spent,
    MAX(o.order_date) as last_order_date
FROM api.users u
LEFT JOIN api.orders o ON u.id = o.user_id
GROUP BY u.id, u.name, u.email, u.role;

CREATE OR REPLACE VIEW api.product_sales_summary AS
SELECT 
    p.id,
    p.name,
    p.category,
    p.price,
    p.stock_quantity,
    COALESCE(COUNT(oi.id), 0) as times_ordered,
    COALESCE(SUM(oi.quantity), 0) as total_quantity_sold,
    COALESCE(SUM(oi.subtotal), 0) as total_revenue
FROM api.products p
LEFT JOIN api.order_items oi ON p.id = oi.product_id
GROUP BY p.id, p.name, p.category, p.price, p.stock_quantity;

-- Grant permissions on views
GRANT SELECT ON api.user_order_summary TO api_user, anon;
GRANT SELECT ON api.product_sales_summary TO api_user, anon;

-- Create function for API health check
CREATE OR REPLACE FUNCTION api.health_check()
RETURNS JSON AS $$
BEGIN
    RETURN json_build_object(
        'status', 'healthy',
        'timestamp', NOW(),
        'environment', 'development',
        'database', current_database(),
        'version', version()
    );
END;
$$ LANGUAGE plpgsql;

-- Grant execute permission on function
GRANT EXECUTE ON FUNCTION api.health_check() TO api_user, anon;