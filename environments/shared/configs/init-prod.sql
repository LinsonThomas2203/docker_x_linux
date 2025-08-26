-- Production Database Initialization Script
-- Optimized for performance and security

-- Create schemas
CREATE SCHEMA IF NOT EXISTS api;
CREATE SCHEMA IF NOT EXISTS monitoring;
CREATE SCHEMA IF NOT EXISTS audit;

-- Create roles with strict permissions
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
    -- Audit role
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'auditor') THEN
        CREATE ROLE auditor NOLOGIN;
    END IF;
    -- Application role
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app_user') THEN
        CREATE ROLE app_user NOLOGIN;
    END IF;
END
$$;

-- Grant schema permissions
GRANT USAGE ON SCHEMA api TO api_user, anon, app_user;
GRANT USAGE ON SCHEMA monitoring TO monitoring, app_user;
GRANT USAGE ON SCHEMA audit TO auditor, app_user;

-- Production tables with enhanced security and constraints
CREATE TABLE IF NOT EXISTS api.users (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL CHECK (LENGTH(TRIM(name)) > 0),
    email VARCHAR(150) UNIQUE NOT NULL CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    role VARCHAR(50) DEFAULT 'user' CHECK (role IN ('admin', 'manager', 'user', 'analyst', 'support', 'customer')),
    is_active BOOLEAN DEFAULT true,
    password_hash VARCHAR(255), -- For production authentication
    last_login TIMESTAMP WITH TIME ZONE,
    failed_login_attempts INTEGER DEFAULT 0,
    locked_until TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    updated_by UUID
);

CREATE TABLE IF NOT EXISTS api.products (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(200) NOT NULL CHECK (LENGTH(TRIM(name)) > 0),
    description TEXT,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    category VARCHAR(100) NOT NULL,
    stock_quantity INTEGER DEFAULT 0 CHECK (stock_quantity >= 0),
    min_stock_level INTEGER DEFAULT 5,
    max_stock_level INTEGER DEFAULT 1000,
    is_active BOOLEAN DEFAULT true,
    sku VARCHAR(50) UNIQUE,
    weight_kg DECIMAL(8,3),
    dimensions_cm VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    updated_by UUID
);

CREATE TABLE IF NOT EXISTS api.orders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES api.users(id) ON DELETE RESTRICT,
    total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
    tax_amount DECIMAL(12,2) DEFAULT 0 CHECK (tax_amount >= 0),
    shipping_amount DECIMAL(12,2) DEFAULT 0 CHECK (shipping_amount >= 0),
    discount_amount DECIMAL(12,2) DEFAULT 0 CHECK (discount_amount >= 0),
    status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled', 'returned')),
    payment_status VARCHAR(50) DEFAULT 'unpaid' CHECK (payment_status IN ('unpaid', 'paid', 'refunded', 'partial')),
    order_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    shipped_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    cancelled_at TIMESTAMP WITH TIME ZONE,
    shipping_address JSONB,
    billing_address JSONB,
    notes TEXT,
    internal_notes TEXT,
    created_by UUID,
    updated_by UUID
);

CREATE TABLE IF NOT EXISTS api.order_items (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES api.orders(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES api.products(id) ON DELETE RESTRICT,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    discount_amount DECIMAL(10,2) DEFAULT 0 CHECK (discount_amount >= 0),
    tax_rate DECIMAL(5,4) DEFAULT 0,
    subtotal DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price - discount_amount) STORED
);

-- Audit tables for compliance
CREATE TABLE IF NOT EXISTS audit.user_changes (
    id SERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    changed_by UUID,
    action VARCHAR(20) NOT NULL, -- INSERT, UPDATE, DELETE
    old_values JSONB,
    new_values JSONB,
    change_timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ip_address INET,
    user_agent TEXT
);

CREATE TABLE IF NOT EXISTS audit.order_changes (
    id SERIAL PRIMARY KEY,
    order_id UUID NOT NULL,
    changed_by UUID,
    action VARCHAR(20) NOT NULL,
    old_values JSONB,
    new_values JSONB,
    change_timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ip_address INET,
    user_agent TEXT
);

-- Monitoring tables
CREATE TABLE IF NOT EXISTS monitoring.system_metrics (
    id SERIAL PRIMARY KEY,
    metric_name VARCHAR(100) NOT NULL,
    metric_value NUMERIC NOT NULL,
    metric_unit VARCHAR(20),
    tags JSONB,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS monitoring.api_performance (
    id SERIAL PRIMARY KEY,
    endpoint VARCHAR(255) NOT NULL,
    method VARCHAR(10) NOT NULL,
    status_code INTEGER,
    response_time_ms INTEGER,
    request_size_bytes INTEGER,
    response_size_bytes INTEGER,
    user_id UUID,
    ip_address INET,
    user_agent TEXT,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS monitoring.error_logs (
    id SERIAL PRIMARY KEY,
    error_type VARCHAR(100),
    error_message TEXT,
    stack_trace TEXT,
    endpoint VARCHAR(255),
    user_id UUID,
    ip_address INET,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create comprehensive indexes for production performance
CREATE INDEX IF NOT EXISTS idx_users_email ON api.users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON api.users(role) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_users_active ON api.users(is_active);
CREATE INDEX IF NOT EXISTS idx_users_created ON api.users(created_at);

CREATE INDEX IF NOT EXISTS idx_products_category ON api.products(category) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_products_active ON api.products(is_active);
CREATE INDEX IF NOT EXISTS idx_products_price ON api.products(price);
CREATE INDEX IF NOT EXISTS idx_products_stock ON api.products(stock_quantity);
CREATE INDEX IF NOT EXISTS idx_products_sku ON api.products(sku);

CREATE INDEX IF NOT EXISTS idx_orders_user_id ON api.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON api.orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_date ON api.orders(order_date);
CREATE INDEX IF NOT EXISTS idx_orders_payment_status ON api.orders(payment_status);

CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON api.order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON api.order_items(product_id);

-- Monitoring indexes
CREATE INDEX IF NOT EXISTS idx_system_metrics_name_time ON monitoring.system_metrics(metric_name, recorded_at);
CREATE INDEX IF NOT EXISTS idx_api_performance_endpoint_time ON monitoring.api_performance(endpoint, recorded_at);
CREATE INDEX IF NOT EXISTS idx_error_logs_type_time ON monitoring.error_logs(error_type, recorded_at);

-- Audit indexes
CREATE INDEX IF NOT EXISTS idx_user_changes_user_time ON audit.user_changes(user_id, change_timestamp);
CREATE INDEX IF NOT EXISTS idx_order_changes_order_time ON audit.order_changes(order_id, change_timestamp);

-- Production analytics views with performance optimization
CREATE OR REPLACE VIEW api.user_analytics AS
SELECT 
    u.id,
    u.name,
    u.email,
    u.role,
    u.is_active,
    u.created_at,
    u.last_login,
    COUNT(o.id) as total_orders,
    COALESCE(SUM(o.total_amount), 0) as lifetime_value,
    COALESCE(AVG(o.total_amount), 0) as avg_order_value,
    MAX(o.order_date) as last_order_date,
    COUNT(CASE WHEN o.order_date > NOW() - INTERVAL '30 days' THEN 1 END) as orders_last_30_days,
    COUNT(CASE WHEN o.order_date > NOW() - INTERVAL '90 days' THEN 1 END) as orders_last_90_days
FROM api.users u
LEFT JOIN api.orders o ON u.id = o.user_id AND o.status != 'cancelled'
WHERE u.is_active = true
GROUP BY u.id, u.name, u.email, u.role, u.is_active, u.created_at, u.last_login;

CREATE OR REPLACE VIEW api.product_performance AS
SELECT 
    p.id,
    p.name,
    p.category,
    p.price,
    p.stock_quantity,
    p.min_stock_level,
    p.is_active,
    COALESCE(COUNT(oi.id), 0) as times_ordered,
    COALESCE(SUM(oi.quantity), 0) as total_quantity_sold,
    COALESCE(SUM(oi.subtotal), 0) as total_revenue,
    COALESCE(AVG(oi.quantity), 0) as avg_quantity_per_order,
    COUNT(DISTINCT oi.order_id) as unique_orders,
    CASE 
        WHEN p.stock_quantity <= p.min_stock_level THEN 'low_stock'
        WHEN p.stock_quantity = 0 THEN 'out_of_stock'
        ELSE 'in_stock'
    END as stock_status
FROM api.products p
LEFT JOIN api.order_items oi ON p.id = oi.product_id
LEFT JOIN api.orders o ON oi.order_id = o.id AND o.status NOT IN ('cancelled', 'returned')
WHERE p.is_active = true
GROUP BY p.id, p.name, p.category, p.price, p.stock_quantity, p.min_stock_level, p.is_active;

-- Production functions with security and performance
CREATE OR REPLACE FUNCTION api.health_check()
RETURNS JSON AS $$
DECLARE
    db_size_mb NUMERIC;
    connection_count INTEGER;
BEGIN
    SELECT pg_size_pretty(pg_database_size(current_database()))::TEXT INTO db_size_mb;
    SELECT COUNT(*) FROM pg_stat_activity WHERE state = 'active' INTO connection_count;
    
    RETURN json_build_object(
        'status', 'healthy',
        'timestamp', NOW(),
        'environment', 'production',
        'database', current_database(),
        'database_size', db_size_mb,
        'active_connections', connection_count,
        'uptime_minutes', EXTRACT(EPOCH FROM (NOW() - pg_postmaster_start_time()))/60
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION api.get_kpi_dashboard()
RETURNS JSON AS $$
DECLARE
    revenue_today NUMERIC;
    revenue_yesterday NUMERIC;
    orders_today INTEGER;
    orders_yesterday INTEGER;
BEGIN
    SELECT COALESCE(SUM(total_amount), 0) INTO revenue_today 
    FROM api.orders 
    WHERE DATE(order_date) = CURRENT_DATE AND status NOT IN ('cancelled', 'returned');
    
    SELECT COALESCE(SUM(total_amount), 0) INTO revenue_yesterday 
    FROM api.orders 
    WHERE DATE(order_date) = CURRENT_DATE - 1 AND status NOT IN ('cancelled', 'returned');
    
    SELECT COUNT(*) INTO orders_today 
    FROM api.orders 
    WHERE DATE(order_date) = CURRENT_DATE;
    
    SELECT COUNT(*) INTO orders_yesterday 
    FROM api.orders 
    WHERE DATE(order_date) = CURRENT_DATE - 1;
    
    RETURN json_build_object(
        'revenue', json_build_object(
            'today', revenue_today,
            'yesterday', revenue_yesterday,
            'growth_pct', CASE WHEN revenue_yesterday > 0 THEN ((revenue_today - revenue_yesterday) / revenue_yesterday * 100) ELSE 0 END
        ),
        'orders', json_build_object(
            'today', orders_today,
            'yesterday', orders_yesterday,
            'growth_pct', CASE WHEN orders_yesterday > 0 THEN ((orders_today - orders_yesterday)::NUMERIC / orders_yesterday * 100) ELSE 0 END
        ),
        'users', json_build_object(
            'total', (SELECT COUNT(*) FROM api.users WHERE is_active = true),
            'new_today', (SELECT COUNT(*) FROM api.users WHERE DATE(created_at) = CURRENT_DATE)
        ),
        'products', json_build_object(
            'total', (SELECT COUNT(*) FROM api.products WHERE is_active = true),
            'low_stock', (SELECT COUNT(*) FROM api.products WHERE stock_quantity <= min_stock_level AND is_active = true)
        )
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Set permissions
GRANT SELECT ON ALL TABLES IN SCHEMA api TO api_user, anon;
GRANT SELECT ON ALL TABLES IN SCHEMA monitoring TO monitoring;
GRANT SELECT ON ALL TABLES IN SCHEMA audit TO auditor;
GRANT EXECUTE ON FUNCTION api.health_check() TO api_user, anon;
GRANT EXECUTE ON FUNCTION api.get_kpi_dashboard() TO api_user, anon;

-- Set default privileges
ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT SELECT ON TABLES TO api_user, anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA monitoring GRANT SELECT ON TABLES TO monitoring;
ALTER DEFAULT PRIVILEGES IN SCHEMA audit GRANT SELECT ON TABLES TO auditor;

-- Create audit triggers
CREATE OR REPLACE FUNCTION audit_user_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit.user_changes(user_id, action, old_values, change_timestamp)
        VALUES (OLD.id, TG_OP, to_jsonb(OLD), NOW());
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit.user_changes(user_id, action, old_values, new_values, change_timestamp)
        VALUES (NEW.id, TG_OP, to_jsonb(OLD), to_jsonb(NEW), NOW());
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit.user_changes(user_id, action, new_values, change_timestamp)
        VALUES (NEW.id, TG_OP, to_jsonb(NEW), NOW());
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create triggers
CREATE TRIGGER audit_users_trigger
    AFTER INSERT OR UPDATE OR DELETE ON api.users
    FOR EACH ROW EXECUTE FUNCTION audit_user_changes();

-- Update timestamp triggers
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