-- Staging Database Initialization Script
-- Creates optimized schema for staging environment with monitoring

-- Create API schema
CREATE SCHEMA IF NOT EXISTS api;
CREATE SCHEMA IF NOT EXISTS monitoring;

-- Create roles with proper permissions
DO $$ 
BEGIN
    -- API roles
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'api_user') THEN
        CREATE ROLE api_user NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'anon') THEN
        CREATE ROLE anon NOLOGIN;
    END IF;
    -- Monitoring role
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'monitoring') THEN
        CREATE ROLE monitoring NOLOGIN;
    END IF;
END
$$;

-- Grant permissions
GRANT USAGE ON SCHEMA api TO api_user, anon;
GRANT USAGE ON SCHEMA monitoring TO monitoring;
GRANT SELECT ON ALL TABLES IN SCHEMA api TO api_user, anon;
GRANT SELECT ON ALL TABLES IN SCHEMA monitoring TO monitoring;
ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT SELECT ON TABLES TO api_user, anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA monitoring GRANT SELECT ON TABLES TO monitoring;

-- Create main business tables
CREATE TABLE IF NOT EXISTS api.users (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    role VARCHAR(50) DEFAULT 'user',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS api.products (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    category VARCHAR(100),
    stock_quantity INTEGER DEFAULT 0 CHECK (stock_quantity >= 0),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS api.orders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES api.users(id) ON DELETE CASCADE,
    total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
    status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
    order_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    shipped_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    notes TEXT
);

CREATE TABLE IF NOT EXISTS api.order_items (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    order_id UUID REFERENCES api.orders(id) ON DELETE CASCADE,
    product_id UUID REFERENCES api.products(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    subtotal DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED
);

-- Create performance indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON api.users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON api.users(role);
CREATE INDEX IF NOT EXISTS idx_users_active ON api.users(is_active);
CREATE INDEX IF NOT EXISTS idx_products_category ON api.products(category);
CREATE INDEX IF NOT EXISTS idx_products_active ON api.products(is_active);
CREATE INDEX IF NOT EXISTS idx_products_price ON api.products(price);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON api.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON api.orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_date ON api.orders(order_date);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON api.order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON api.order_items(product_id);

-- Insert staging test data (more realistic dataset)
INSERT INTO api.users (name, email, role) VALUES
('Admin User', 'admin@company.com', 'admin'),
('Manager John', 'manager@company.com', 'manager'),
('Sales Rep Alice', 'alice@company.com', 'sales'),
('Customer Bob', 'bob@customer.com', 'customer'),
('Customer Carol', 'carol@customer.com', 'customer'),
('Analyst Dave', 'dave@company.com', 'analyst'),
('Support Emma', 'emma@company.com', 'support')
ON CONFLICT (email) DO NOTHING;

INSERT INTO api.products (name, description, price, category, stock_quantity) VALUES
('Enterprise Laptop', 'High-performance laptop for business', 1599.99, 'Hardware', 25),
('Wireless Keyboard Pro', 'Professional wireless keyboard', 129.99, 'Accessories', 150),
('4K Monitor Ultra', '32-inch 4K professional monitor', 699.99, 'Hardware', 40),
('Software License Pro', 'Annual software license', 299.99, 'Software', 1000),
('Cloud Storage Plan', '1TB cloud storage subscription', 99.99, 'Services', 9999),
('Security Suite', 'Complete security software package', 199.99, 'Software', 500),
('Training Course', 'Professional development course', 449.99, 'Education', 100)
ON CONFLICT DO NOTHING;

-- Create monitoring tables
CREATE TABLE IF NOT EXISTS monitoring.system_metrics (
    id SERIAL PRIMARY KEY,
    metric_name VARCHAR(100) NOT NULL,
    metric_value NUMERIC NOT NULL,
    metric_unit VARCHAR(20),
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS monitoring.api_logs (
    id SERIAL PRIMARY KEY,
    endpoint VARCHAR(255) NOT NULL,
    method VARCHAR(10) NOT NULL,
    status_code INTEGER,
    response_time_ms INTEGER,
    user_agent TEXT,
    ip_address INET,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for monitoring tables
CREATE INDEX IF NOT EXISTS idx_system_metrics_name ON monitoring.system_metrics(metric_name);
CREATE INDEX IF NOT EXISTS idx_system_metrics_time ON monitoring.system_metrics(recorded_at);
CREATE INDEX IF NOT EXISTS idx_api_logs_endpoint ON monitoring.api_logs(endpoint);
CREATE INDEX IF NOT EXISTS idx_api_logs_time ON monitoring.api_logs(recorded_at);

-- Create advanced analytics views
CREATE OR REPLACE VIEW api.user_analytics AS
SELECT 
    u.id,
    u.name,
    u.email,
    u.role,
    u.created_at,
    COUNT(o.id) as total_orders,
    COALESCE(SUM(o.total_amount), 0) as lifetime_value,
    COALESCE(AVG(o.total_amount), 0) as avg_order_value,
    MAX(o.order_date) as last_order_date,
    COUNT(CASE WHEN o.order_date > NOW() - INTERVAL '30 days' THEN 1 END) as orders_last_30_days
FROM api.users u
LEFT JOIN api.orders o ON u.id = o.user_id
GROUP BY u.id, u.name, u.email, u.role, u.created_at;

CREATE OR REPLACE VIEW api.product_analytics AS
SELECT 
    p.id,
    p.name,
    p.category,
    p.price,
    p.stock_quantity,
    COALESCE(COUNT(oi.id), 0) as times_ordered,
    COALESCE(SUM(oi.quantity), 0) as total_quantity_sold,
    COALESCE(SUM(oi.subtotal), 0) as total_revenue,
    COALESCE(AVG(oi.quantity), 0) as avg_quantity_per_order,
    COUNT(DISTINCT oi.order_id) as unique_orders
FROM api.products p
LEFT JOIN api.order_items oi ON p.id = oi.product_id
LEFT JOIN api.orders o ON oi.order_id = o.id
WHERE o.status != 'cancelled' OR o.status IS NULL
GROUP BY p.id, p.name, p.category, p.price, p.stock_quantity;

CREATE OR REPLACE VIEW api.sales_summary AS
SELECT 
    DATE_TRUNC('day', o.order_date) as order_date,
    COUNT(*) as total_orders,
    SUM(o.total_amount) as daily_revenue,
    AVG(o.total_amount) as avg_order_value,
    COUNT(DISTINCT o.user_id) as unique_customers
FROM api.orders o
WHERE o.status != 'cancelled'
GROUP BY DATE_TRUNC('day', o.order_date)
ORDER BY order_date DESC;

-- Grant permissions on views
GRANT SELECT ON api.user_analytics TO api_user, anon;
GRANT SELECT ON api.product_analytics TO api_user, anon;
GRANT SELECT ON api.sales_summary TO api_user, anon;

-- Create functions for API
CREATE OR REPLACE FUNCTION api.health_check()
RETURNS JSON AS $$
BEGIN
    RETURN json_build_object(
        'status', 'healthy',
        'timestamp', NOW(),
        'environment', 'staging',
        'database', current_database(),
        'version', version(),
        'total_users', (SELECT COUNT(*) FROM api.users),
        'total_products', (SELECT COUNT(*) FROM api.products),
        'total_orders', (SELECT COUNT(*) FROM api.orders)
    );
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION api.get_dashboard_stats()
RETURNS JSON AS $$
BEGIN
    RETURN json_build_object(
        'users', json_build_object(
            'total', (SELECT COUNT(*) FROM api.users),
            'active', (SELECT COUNT(*) FROM api.users WHERE is_active = true),
            'new_this_month', (SELECT COUNT(*) FROM api.users WHERE created_at > DATE_TRUNC('month', NOW()))
        ),
        'products', json_build_object(
            'total', (SELECT COUNT(*) FROM api.products),
            'active', (SELECT COUNT(*) FROM api.products WHERE is_active = true),
            'low_stock', (SELECT COUNT(*) FROM api.products WHERE stock_quantity < 10)
        ),
        'orders', json_build_object(
            'total', (SELECT COUNT(*) FROM api.orders),
            'pending', (SELECT COUNT(*) FROM api.orders WHERE status = 'pending'),
            'revenue_today', (SELECT COALESCE(SUM(total_amount), 0) FROM api.orders WHERE DATE(order_date) = CURRENT_DATE)
        )
    );
END;
$$ LANGUAGE plpgsql;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION api.health_check() TO api_user, anon;
GRANT EXECUTE ON FUNCTION api.get_dashboard_stats() TO api_user, anon;

-- Create trigger for updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON api.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON api.products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();