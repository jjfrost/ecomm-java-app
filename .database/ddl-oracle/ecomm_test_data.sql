-- Oracle E-Commerce Deterministic Parity Data
-- Inserts the same 20 fixture rows into each physical application table.
-- IDs, timestamps, text, and numeric values are fixed so an equivalent
-- PostgreSQL fixture can produce byte-for-byte comparable business data.
-- Fixture version: ECOMM_PARITY_V1
-- Base timestamp: 2025-01-15 12:00:00 +00:00
--
-- Run with SQLcl, SQL*Plus, or SQL Developer "Run Script" while connected
-- directly as ECOMM. The application tables must be empty.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET VERIFY OFF

DECLARE
    c_row_count CONSTANT PLS_INTEGER := 20;
    c_base_timestamp CONSTANT TIMESTAMP WITH TIME ZONE :=
        TO_TIMESTAMP_TZ(
            '2025-01-15 12:00:00 +00:00',
            'YYYY-MM-DD HH24:MI:SS TZH:TZM'
        );
    c_base_date CONSTANT DATE := DATE '2025-01-15';

    TYPE t_number_map IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    TYPE t_varchar_map IS TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;
    TYPE t_table_names IS TABLE OF VARCHAR2(30);

    v_table_names t_table_names := t_table_names(
        'AUDIT_EVENTS',
        'CARRIER_EVENTS',
        'CART_ITEMS',
        'CATEGORIES',
        'COUNTRIES',
        'COUPONS',
        'CUSTOMER_ADDRESSES',
        'CUSTOMER_PREFERENCES',
        'CUSTOMERS',
        'DEPARTMENTS',
        'EMPLOYEES',
        'FRAUD_REVIEW_QUEUE',
        'GOODS_RECEIPTS',
        'INVENTORY',
        'INVENTORY_AUDIT_LOG',
        'INVENTORY_RESERVATIONS',
        'JOBS',
        'LOCATIONS',
        'LOYALTY_ACCOUNTS',
        'LOYALTY_TRANSACTIONS',
        'ORDER_ITEMS',
        'ORDER_STATUS_HISTORY',
        'ORDERS',
        'PAYMENT_ATTEMPTS',
        'PAYMENTS',
        'PRICE_LIST_ITEMS',
        'PRICE_LISTS',
        'PRODUCT_ATTRIBUTE_VALUES',
        'PRODUCT_ATTRIBUTES',
        'PRODUCT_BUNDLE_ITEMS',
        'PRODUCT_BUNDLES',
        'PRODUCT_IMAGES',
        'PRODUCTS',
        'PROMOTION_RULES',
        'PROMOTIONS',
        'PURCHASE_ORDER_ITEMS',
        'PURCHASE_ORDERS',
        'REFUNDS',
        'REGIONS',
        'RETURN_ITEMS',
        'RETURN_REQUESTS',
        'SHIPMENT_ITEMS',
        'SHIPMENTS',
        'SHOPPING_CARTS',
        'STOCK_MOVEMENTS',
        'SUPPLIER_PRODUCTS',
        'SUPPLIERS',
        'WAREHOUSES'
    );

    v_region_ids t_number_map;
    v_country_ids t_varchar_map;
    v_location_ids t_number_map;
    v_job_ids t_varchar_map;
    v_department_ids t_number_map;
    v_employee_ids t_number_map;
    v_customer_ids t_number_map;
    v_category_ids t_number_map;
    v_product_ids t_number_map;
    v_product_prices t_number_map;
    v_attribute_ids t_number_map;
    v_bundle_ids t_number_map;
    v_warehouse_ids t_number_map;
    v_inventory_ids t_number_map;
    v_cart_ids t_number_map;
    v_loyalty_account_ids t_number_map;
    v_loyalty_points t_number_map;
    v_price_list_ids t_number_map;
    v_promotion_ids t_number_map;
    v_order_ids t_number_map;
    v_order_item_ids t_number_map;
    v_order_totals t_number_map;
    v_order_quantities t_number_map;
    v_payment_ids t_number_map;
    v_shipment_ids t_number_map;
    v_supplier_ids t_number_map;
    v_supplier_product_ids t_number_map;
    v_supplier_costs t_number_map;
    v_purchase_order_ids t_number_map;
    v_purchase_order_item_ids t_number_map;
    v_return_request_ids t_number_map;

    v_existing_count NUMBER;
    v_object_count NUMBER;
    v_trigger_status VARCHAR2(20);
    v_fixture_suffix VARCHAR2(20);
    v_attribute_type VARCHAR2(20);
    v_attribute_value VARCHAR2(1000);
    v_loyalty_tier VARCHAR2(20);
    v_manager_id NUMBER;

    PROCEDURE restart_sequence(
        p_sequence_name IN VARCHAR2,
        p_start_with IN NUMBER
    ) IS
    BEGIN
        EXECUTE IMMEDIATE
            'ALTER SEQUENCE ' ||
            DBMS_ASSERT.SIMPLE_SQL_NAME(p_sequence_name) ||
            ' RESTART START WITH ' ||
            TO_CHAR(p_start_with, 'FM9999999990');
    END restart_sequence;
BEGIN
    IF USER <> 'ECOMM' THEN
        RAISE_APPLICATION_ERROR(
            -20800,
            'Connect directly as ECOMM before running data.sql'
        );
    END IF;

    SELECT COUNT(*)
      INTO v_object_count
      FROM user_tables
     WHERE table_name IN (
        'AUDIT_EVENTS',
        'CARRIER_EVENTS',
        'CART_ITEMS',
        'CATEGORIES',
        'COUNTRIES',
        'COUPONS',
        'CUSTOMER_ADDRESSES',
        'CUSTOMER_PREFERENCES',
        'CUSTOMERS',
        'DEPARTMENTS',
        'EMPLOYEES',
        'FRAUD_REVIEW_QUEUE',
        'GOODS_RECEIPTS',
        'INVENTORY',
        'INVENTORY_AUDIT_LOG',
        'INVENTORY_RESERVATIONS',
        'JOBS',
        'LOCATIONS',
        'LOYALTY_ACCOUNTS',
        'LOYALTY_TRANSACTIONS',
        'ORDER_ITEMS',
        'ORDER_STATUS_HISTORY',
        'ORDERS',
        'PAYMENT_ATTEMPTS',
        'PAYMENTS',
        'PRICE_LIST_ITEMS',
        'PRICE_LISTS',
        'PRODUCT_ATTRIBUTE_VALUES',
        'PRODUCT_ATTRIBUTES',
        'PRODUCT_BUNDLE_ITEMS',
        'PRODUCT_BUNDLES',
        'PRODUCT_IMAGES',
        'PRODUCTS',
        'PROMOTION_RULES',
        'PROMOTIONS',
        'PURCHASE_ORDER_ITEMS',
        'PURCHASE_ORDERS',
        'REFUNDS',
        'REGIONS',
        'RETURN_ITEMS',
        'RETURN_REQUESTS',
        'SHIPMENT_ITEMS',
        'SHIPMENTS',
        'SHOPPING_CARTS',
        'STOCK_MOVEMENTS',
        'SUPPLIER_PRODUCTS',
        'SUPPLIERS',
        'WAREHOUSES'
    );

    IF v_object_count <> v_table_names.COUNT THEN
        RAISE_APPLICATION_ERROR(
            -20801,
            'Expected 48 application tables but found ' || v_object_count
        );
    END IF;

    FOR i IN 1 .. v_table_names.COUNT LOOP
        EXECUTE IMMEDIATE
            'SELECT COUNT(*) FROM ' || DBMS_ASSERT.SQL_OBJECT_NAME(v_table_names(i))
            INTO v_existing_count;
        IF v_existing_count <> 0 THEN
            RAISE_APPLICATION_ERROR(
                -20802,
                'Table ' || v_table_names(i) || ' is not empty'
            );
        END IF;
    END LOOP;

    SELECT status
      INTO v_trigger_status
      FROM user_triggers
     WHERE trigger_name = 'TRG_INVENTORY_AUDIT';

    IF v_trigger_status <> 'ENABLED' THEN
        RAISE_APPLICATION_ERROR(
            -20803,
            'TRG_INVENTORY_AUDIT must be enabled'
        );
    END IF;

    SELECT COUNT(*)
      INTO v_object_count
      FROM user_mviews
     WHERE mview_name = 'PRODUCT_SALES_MV';

    IF v_object_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20804,
            'PRODUCT_SALES_MV must exist before loading data'
        );
    END IF;

    -- Fixed sequence ranges make primary keys identical across engines.
    restart_sequence('REGION_SEQ', 1001);
    restart_sequence('LOCATION_SEQ', 2001);
    restart_sequence('DEPARTMENT_SEQ', 3001);
    restart_sequence('EMPLOYEES_SEQ', 4001);
    restart_sequence('CUSTOMER_SEQ', 5001);
    restart_sequence('CATEGORY_SEQ', 6001);
    restart_sequence('PRODUCT_SEQ', 7001);
    restart_sequence('INVENTORY_SEQ', 8001);
    restart_sequence('PRODUCT_ATTRIBUTE_SEQ', 9001);
    restart_sequence('PRODUCT_ATTRIBUTE_VALUE_SEQ', 10001);
    restart_sequence('PRODUCT_BUNDLE_SEQ', 11001);
    restart_sequence('PRODUCT_BUNDLE_ITEM_SEQ', 12001);
    restart_sequence('PRODUCT_IMAGE_SEQ', 13001);
    restart_sequence('CUSTOMER_ADDRESS_SEQ', 14001);
    restart_sequence('CUSTOMER_PREFERENCE_SEQ', 15001);
    restart_sequence('SHOPPING_CART_SEQ', 16001);
    restart_sequence('CART_ITEM_SEQ', 17001);
    restart_sequence('LOYALTY_ACCOUNT_SEQ', 18001);
    restart_sequence('LOYALTY_TRANSACTION_SEQ', 19001);
    restart_sequence('PRICE_LIST_SEQ', 20001);
    restart_sequence('PRICE_LIST_ITEM_SEQ', 21001);
    restart_sequence('PROMOTION_SEQ', 22001);
    restart_sequence('PROMOTION_RULE_SEQ', 23001);
    restart_sequence('COUPON_SEQ', 24001);
    restart_sequence('ORDER_SEQ', 25001);
    restart_sequence('ORDER_ITEM_SEQ', 26001);
    restart_sequence('ORDER_STATUS_HISTORY_SEQ', 27001);
    restart_sequence('PAYMENT_SEQ', 28001);
    restart_sequence('PAYMENT_ATTEMPT_SEQ', 29001);
    restart_sequence('REFUND_SEQ', 30001);
    restart_sequence('FRAUD_REVIEW_SEQ', 31001);
    restart_sequence('INVENTORY_RESERVATION_SEQ', 32001);
    restart_sequence('STOCK_MOVEMENT_SEQ', 33001);
    restart_sequence('WAREHOUSE_SEQ', 34001);
    restart_sequence('SHIPMENT_SEQ', 35001);
    restart_sequence('SHIPMENT_ITEM_SEQ', 36001);
    restart_sequence('CARRIER_EVENT_SEQ', 37001);
    restart_sequence('SUPPLIER_SEQ', 38001);
    restart_sequence('SUPPLIER_PRODUCT_SEQ', 39001);
    restart_sequence('PURCHASE_ORDER_SEQ', 40001);
    restart_sequence('PURCHASE_ORDER_ITEM_SEQ', 41001);
    restart_sequence('GOODS_RECEIPT_SEQ', 42001);
    restart_sequence('RETURN_REQUEST_SEQ', 43001);
    restart_sequence('RETURN_ITEM_SEQ', 44001);
    restart_sequence('AUDIT_EVENT_SEQ', 45001);
    restart_sequence('INVENTORY_AUDIT_SEQ', 46001);

    DBMS_SESSION.SET_IDENTIFIER('seed-loader');

    -- Workforce hierarchy.
    FOR i IN 1 .. c_row_count LOOP
        v_region_ids(i) := region_seq.NEXTVAL;
        v_country_ids(i) := 'A' || CHR(64 + i);
        v_location_ids(i) := location_seq.NEXTVAL;
        v_job_ids(i) := 'JOB' || LPAD(i, 2, '0');
        v_department_ids(i) := department_seq.NEXTVAL;

        INSERT INTO regions (region_id, region_name)
        VALUES (
            v_region_ids(i),
            'Region ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0'))
        );

        INSERT INTO countries (
            country_id,
            country_name,
            region_id
        ) VALUES (
            v_country_ids(i),
            'Country ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            v_region_ids(i)
        );

        INSERT INTO locations (
            location_id,
            street_address,
            postal_code,
            city,
            state_province,
            country_id
        ) VALUES (
            v_location_ids(i),
            TRUNC((100 + MOD(i * 37, (9999) - (100)))) || ' ' || ('Name' || LPAD(i, 2, '0')) || ' Avenue',
            LPAD(TRUNC((10000 + MOD(i * 37, (99999) - (10000)))), 5, '0'),
            ('Name' || LPAD(i, 2, '0')),
            ('Name' || LPAD(i, 2, '0')),
            v_country_ids(i)
        );

        INSERT INTO jobs (
            job_id,
            job_title,
            min_salary,
            max_salary
        ) VALUES (
            v_job_ids(i),
            'Role ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            40000 + (i * 1000),
            120000 + (i * 2000)
        );

        INSERT INTO departments (
            department_id,
            department_name,
            manager_id,
            location_id
        ) VALUES (
            v_department_ids(i),
            'Department ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            NULL,
            v_location_ids(i)
        );
    END LOOP;

    FOR i IN 1 .. c_row_count LOOP
        v_employee_ids(i) := employees_seq.NEXTVAL;
        IF i = 1 THEN
            v_manager_id := NULL;
        ELSE
            v_manager_id := v_employee_ids(i - 1);
        END IF;

        INSERT INTO employees (
            employee_id,
            first_name,
            last_name,
            email,
            phone_number,
            hire_date,
            job_id,
            salary,
            commission_pct,
            manager_id,
            department_id
        ) VALUES (
            v_employee_ids(i),
            ('Name' || LPAD(i, 2, '0')),
            ('Name' || LPAD(i, 2, '0')),
            'emp' || LPAD(i, 2, '0') || '@example.test',
            '+1-555-' || LPAD(1000 + i, 4, '0'),
            c_base_date - TRUNC((30 + MOD(i * 37, (2500) - (30)))),
            v_job_ids(i),
            60000 + (i * 1500),
            0.05,
            v_manager_id,
            v_department_ids(i)
        );

        UPDATE departments
           SET manager_id = v_employee_ids(i)
         WHERE department_id = v_department_ids(i);
    END LOOP;

    -- Customers, catalog, and inventory.
    FOR i IN 1 .. c_row_count LOOP
        v_customer_ids(i) := customer_seq.NEXTVAL;
        v_category_ids(i) := category_seq.NEXTVAL;
        v_product_ids(i) := product_seq.NEXTVAL;
        v_product_prices(i) := ROUND(50 + (i * 17.25), 2);
        v_fixture_suffix := UPPER(LPAD(i, 6, '0'));

        INSERT INTO customers (
            customer_id,
            name,
            email,
            home_address_street,
            home_address_city,
            home_address_zip,
            created_at,
            updated_at,
            is_active
        ) VALUES (
            v_customer_ids(i),
            ('Name' || LPAD(i, 2, '0')) || ' ' || ('Name' || LPAD(i, 2, '0')),
            'customer' || LPAD(i, 2, '0') || '.' ||
                LOWER(v_fixture_suffix) || '@example.test',
            TRUNC((100 + MOD(i * 37, (9999) - (100)))) || ' ' || ('Name' || LPAD(i, 2, '0')) || ' Street',
            ('Name' || LPAD(i, 2, '0')),
            LPAD(TRUNC((10000 + MOD(i * 37, (99999) - (10000)))), 5, '0'),
            c_base_timestamp - NUMTODSINTERVAL(i * 3, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            'Y'
        );

        INSERT INTO categories (category_id, category_name)
        VALUES (
            v_category_ids(i),
            'Category ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0'))
        );

        INSERT INTO products (
            product_id,
            sku,
            name,
            description,
            price,
            is_active,
            created_at,
            updated_at,
            category_id
        ) VALUES (
            v_product_ids(i),
            'SKU-' || LPAD(i, 3, '0') || '-' || v_fixture_suffix,
            'Product ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            'Generated product description for demonstration row ' || i,
            v_product_prices(i),
            'Y',
            c_base_timestamp - NUMTODSINTERVAL(i * 2, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'HOUR'),
            v_category_ids(i)
        );

        v_inventory_ids(i) := inventory_seq.NEXTVAL;
        INSERT INTO inventory (
            inventory_id,
            product_id,
            quantity_on_hand,
            quantity_reserved,
            reorder_level,
            maximum_stock,
            location,
            last_updated,
            created_at
        ) VALUES (
            v_inventory_ids(i),
            v_product_ids(i),
            100 + i,
            0,
            20,
            500,
            'BIN-' || LPAD(i, 3, '0'),
            c_base_timestamp,
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );
    END LOOP;

    UPDATE inventory_audit_log
       SET changed_by = 'seed-loader',
           changed_at = c_base_timestamp
     WHERE operation = 'INSERT';

    IF SQL%ROWCOUNT <> c_row_count THEN
        RAISE_APPLICATION_ERROR(
            -20806,
            'Expected 20 trigger-generated inventory audit rows'
        );
    END IF;

    -- Catalog details.
    FOR i IN 1 .. c_row_count LOOP
        v_attribute_ids(i) := product_attribute_seq.NEXTVAL;
        v_attribute_type := CASE MOD(i - 1, 4)
            WHEN 0 THEN 'TEXT'
            WHEN 1 THEN 'NUMBER'
            WHEN 2 THEN 'BOOLEAN'
            ELSE 'DATE'
        END;
        v_attribute_value := CASE v_attribute_type
            WHEN 'TEXT' THEN 'Value ' || ('Name' || LPAD(i, 2, '0'))
            WHEN 'NUMBER' THEN TO_CHAR(i * 10, 'FM9999999990')
            WHEN 'BOOLEAN' THEN CASE WHEN MOD(i, 2) = 0 THEN 'true' ELSE 'false' END
            ELSE TO_CHAR(c_base_date + i, 'YYYY-MM-DD')
        END;

        INSERT INTO product_attributes (
            attribute_id,
            attribute_name,
            data_type,
            is_required
        ) VALUES (
            v_attribute_ids(i),
            'Attribute ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            v_attribute_type,
            CASE WHEN MOD(i, 3) = 0 THEN 'Y' ELSE 'N' END
        );

        INSERT INTO product_attribute_values (
            value_id,
            product_id,
            attribute_id,
            attribute_value
        ) VALUES (
            product_attribute_value_seq.NEXTVAL,
            v_product_ids(i),
            v_attribute_ids(i),
            v_attribute_value
        );

        v_bundle_ids(i) := product_bundle_seq.NEXTVAL;
        INSERT INTO product_bundles (
            bundle_id,
            bundle_name,
            description,
            price,
            is_active,
            created_at,
            updated_at
        ) VALUES (
            v_bundle_ids(i),
            'Bundle ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            'Generated bundle containing product row ' || i,
            ROUND(v_product_prices(i) * 0.90, 2),
            'Y',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO product_bundle_items (
            bundle_item_id,
            bundle_id,
            product_id,
            quantity
        ) VALUES (
            product_bundle_item_seq.NEXTVAL,
            v_bundle_ids(i),
            v_product_ids(i),
            1
        );

        INSERT INTO product_images (
            image_id,
            product_id,
            image_url,
            alt_text,
            sort_order,
            is_primary
        ) VALUES (
            product_image_seq.NEXTVAL,
            v_product_ids(i),
            'https://images.example.test/products/' || v_product_ids(i) || '.jpg',
            'Generated image for product ' || i,
            0,
            'Y'
        );
    END LOOP;

    -- Customer addresses, preferences, carts, and loyalty.
    FOR i IN 1 .. c_row_count LOOP
        INSERT INTO customer_addresses (
            address_id,
            customer_id,
            address_type,
            label,
            street,
            city,
            state,
            zip,
            country_code,
            is_default,
            created_at,
            updated_at
        ) VALUES (
            customer_address_seq.NEXTVAL,
            v_customer_ids(i),
            'SHIPPING',
            'Primary Address ' || i,
            TRUNC((100 + MOD(i * 37, (9999) - (100)))) || ' ' || ('Name' || LPAD(i, 2, '0')) || ' Road',
            ('Name' || LPAD(i, 2, '0')),
            ('Name' || LPAD(i, 2, '0')),
            LPAD(TRUNC((10000 + MOD(i * 37, (99999) - (10000)))), 5, '0'),
            v_country_ids(i),
            'Y',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO customer_preferences (
            preference_id,
            customer_id,
            preference_key,
            preference_value,
            created_at,
            updated_at
        ) VALUES (
            customer_preference_seq.NEXTVAL,
            v_customer_ids(i),
            'preferred_channel',
            CASE MOD(i, 3)
                WHEN 0 THEN 'EMAIL'
                WHEN 1 THEN 'SMS'
                ELSE 'PUSH'
            END,
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        v_cart_ids(i) := shopping_cart_seq.NEXTVAL;
        INSERT INTO shopping_carts (
            cart_id,
            customer_id,
            status,
            coupon_code,
            expires_at,
            created_at,
            updated_at
        ) VALUES (
            v_cart_ids(i),
            v_customer_ids(i),
            'CHECKED_OUT',
            'COUPON-' || LPAD(i, 3, '0'),
            c_base_timestamp + NUMTODSINTERVAL(30, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO cart_items (
            cart_item_id,
            cart_id,
            product_id,
            quantity,
            unit_price,
            unit_discount,
            created_at,
            updated_at
        ) VALUES (
            cart_item_seq.NEXTVAL,
            v_cart_ids(i),
            v_product_ids(i),
            1,
            v_product_prices(i),
            ROUND(v_product_prices(i) * 0.05, 2),
            c_base_timestamp - NUMTODSINTERVAL(i, 'HOUR'),
            c_base_timestamp
        );

        v_loyalty_points(i) := TRUNC((100 + MOD(i * 37, (15000) - (100))));
        v_loyalty_tier := CASE
            WHEN v_loyalty_points(i) >= 10000 THEN 'PLATINUM'
            WHEN v_loyalty_points(i) >= 5000 THEN 'GOLD'
            WHEN v_loyalty_points(i) >= 1000 THEN 'SILVER'
            ELSE 'BRONZE'
        END;
        v_loyalty_account_ids(i) := loyalty_account_seq.NEXTVAL;

        INSERT INTO loyalty_accounts (
            loyalty_account_id,
            customer_id,
            points_balance,
            tier,
            created_at,
            updated_at
        ) VALUES (
            v_loyalty_account_ids(i),
            v_customer_ids(i),
            v_loyalty_points(i),
            v_loyalty_tier,
            c_base_timestamp - NUMTODSINTERVAL(i * 2, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO loyalty_transactions (
            loyalty_transaction_id,
            loyalty_account_id,
            customer_id,
            transaction_type,
            points_delta,
            balance_after,
            external_reference,
            description,
            created_at
        ) VALUES (
            loyalty_transaction_seq.NEXTVAL,
            v_loyalty_account_ids(i),
            v_customer_ids(i),
            'CREDIT',
            v_loyalty_points(i),
            v_loyalty_points(i),
            'SEED-LOYALTY-' || LPAD(i, 3, '0'),
            'Initial generated loyalty credit',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );
    END LOOP;

    -- Pricing and promotions.
    FOR i IN 1 .. c_row_count LOOP
        v_price_list_ids(i) := price_list_seq.NEXTVAL;
        INSERT INTO price_lists (
            price_list_id,
            name,
            currency_code,
            valid_from,
            valid_to,
            is_active,
            priority,
            created_at,
            updated_at
        ) VALUES (
            v_price_list_ids(i),
            'Price List ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            'USD',
            c_base_timestamp - NUMTODSINTERVAL(30, 'DAY'),
            c_base_timestamp + NUMTODSINTERVAL(365, 'DAY'),
            'Y',
            i,
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO price_list_items (
            price_list_item_id,
            price_list_id,
            product_id,
            price,
            minimum_quantity,
            valid_from,
            valid_to,
            created_at,
            updated_at
        ) VALUES (
            price_list_item_seq.NEXTVAL,
            v_price_list_ids(i),
            v_product_ids(i),
            ROUND(v_product_prices(i) * 0.95, 2),
            1,
            c_base_timestamp - NUMTODSINTERVAL(30, 'DAY'),
            c_base_timestamp + NUMTODSINTERVAL(365, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        v_promotion_ids(i) := promotion_seq.NEXTVAL;
        INSERT INTO promotions (
            promotion_id,
            name,
            description,
            discount_type,
            discount_value,
            valid_from,
            valid_to,
            is_active,
            priority,
            usage_limit,
            usage_count,
            created_at,
            updated_at
        ) VALUES (
            v_promotion_ids(i),
            'Promotion ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            'Generated promotion for demonstration row ' || i,
            CASE WHEN MOD(i, 2) = 0 THEN 'PERCENTAGE' ELSE 'FIXED_AMOUNT' END,
            CASE WHEN MOD(i, 2) = 0 THEN 10 ELSE 5 END,
            c_base_timestamp - NUMTODSINTERVAL(10, 'DAY'),
            c_base_timestamp + NUMTODSINTERVAL(90, 'DAY'),
            'Y',
            i,
            1000,
            i,
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );

        INSERT INTO promotion_rules (
            promotion_rule_id,
            promotion_id,
            rule_type,
            rule_operator,
            rule_value,
            created_at
        ) VALUES (
            promotion_rule_seq.NEXTVAL,
            v_promotion_ids(i),
            'MINIMUM_SUBTOTAL',
            'GREATER_THAN_OR_EQUAL',
            TO_CHAR(20 + i, 'FM9999999990'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        INSERT INTO coupons (
            coupon_id,
            code,
            promotion_id,
            valid_from,
            valid_to,
            usage_limit,
            usage_count,
            per_customer_limit,
            is_active,
            created_at,
            updated_at
        ) VALUES (
            coupon_seq.NEXTVAL,
            'COUPON-' || LPAD(i, 3, '0'),
            v_promotion_ids(i),
            c_base_timestamp - NUMTODSINTERVAL(10, 'DAY'),
            c_base_timestamp + NUMTODSINTERVAL(90, 'DAY'),
            100,
            i,
            2,
            'Y',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp
        );
    END LOOP;

    -- Orders and payments.
    FOR i IN 1 .. c_row_count LOOP
        v_order_quantities(i) := TRUNC((1 + MOD(i * 37, (5) - (1))));
        v_order_totals(i) := ROUND(
            v_product_prices(i) * v_order_quantities(i),
            2
        );
        v_order_ids(i) := order_seq.NEXTVAL;

        INSERT INTO orders (
            order_id,
            customer_id,
            order_date,
            status,
            total_amount,
            created_at,
            updated_at
        ) VALUES (
            v_order_ids(i),
            v_customer_ids(i),
            c_base_timestamp - NUMTODSINTERVAL(30 + i, 'DAY'),
            'DELIVERED',
            v_order_totals(i),
            c_base_timestamp - NUMTODSINTERVAL(31 + i, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        v_order_item_ids(i) := order_item_seq.NEXTVAL;
        INSERT INTO order_items (
            order_item_id,
            order_id,
            product_id,
            quantity,
            unit_price
        ) VALUES (
            v_order_item_ids(i),
            v_order_ids(i),
            v_product_ids(i),
            v_order_quantities(i),
            v_product_prices(i)
        );

        INSERT INTO order_status_history (
            history_id,
            order_id,
            previous_status,
            new_status,
            changed_at,
            changed_by,
            notes
        ) VALUES (
            order_status_history_seq.NEXTVAL,
            v_order_ids(i),
            'SHIPPED',
            'DELIVERED',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            'seed-loader',
            'Generated delivery completion'
        );

        v_payment_ids(i) := payment_seq.NEXTVAL;
        INSERT INTO payments (
            payment_id,
            order_id,
            customer_id,
            payment_method,
            amount,
            paid_at,
            confirmation,
            created_at,
            processor_transaction_id,
            payment_status,
            failure_reason
        ) VALUES (
            v_payment_ids(i),
            v_order_ids(i),
            v_customer_ids(i),
            CASE MOD(i, 5)
                WHEN 0 THEN 'CARD'
                WHEN 1 THEN 'DIGITAL_WALLET'
                WHEN 2 THEN 'BANK_TRANSFER'
                WHEN 3 THEN 'GIFT_CARD'
                ELSE 'CASH_ON_DELIVERY'
            END,
            v_order_totals(i),
            c_base_timestamp - NUMTODSINTERVAL(30 + i, 'DAY'),
            'CONF-' || LPAD(i, 4, '0'),
            c_base_timestamp - NUMTODSINTERVAL(31 + i, 'DAY'),
            'TXN-' || LPAD(i, 6, '0') || '-' || LPAD(i, 6, '0'),
            'PARTIALLY_REFUNDED',
            NULL
        );

        INSERT INTO payment_attempts (
            payment_attempt_id,
            payment_id,
            attempt_number,
            idempotency_key,
            attempt_status,
            processor_transaction_id,
            failure_reason,
            attempted_at
        ) VALUES (
            payment_attempt_seq.NEXTVAL,
            v_payment_ids(i),
            1,
            'PAY-ATTEMPT-' || LPAD(i, 4, '0'),
            'SUCCEEDED',
            'ATTEMPT-TXN-' || LPAD(i, 4, '0'),
            NULL,
            c_base_timestamp - NUMTODSINTERVAL(31 + i, 'DAY')
        );

        INSERT INTO refunds (
            refund_id,
            payment_id,
            amount,
            reason,
            refund_status,
            processor_refund_id,
            idempotency_key,
            requested_at,
            processed_at
        ) VALUES (
            refund_seq.NEXTVAL,
            v_payment_ids(i),
            ROUND(v_order_totals(i) * 0.10, 2),
            'Generated partial refund for demonstration',
            'COMPLETED',
            'REFUND-' || LPAD(i, 4, '0'),
            'REFUND-IDEMP-' || LPAD(i, 4, '0'),
            c_base_timestamp - NUMTODSINTERVAL(i + 2, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        INSERT INTO fraud_review_queue (
            fraud_review_id,
            payment_id,
            order_id,
            customer_id,
            risk_score,
            risk_reason,
            review_status,
            queued_at,
            reviewed_at,
            reviewed_by,
            review_notes
        ) VALUES (
            fraud_review_seq.NEXTVAL,
            v_payment_ids(i),
            v_order_ids(i),
            v_customer_ids(i),
            ROUND((1 + MOD(i * 37, (99) - (1))), 2),
            '{"ruleCode":"RULE_' || LPAD(i, 2, '0') ||
                '","description":"Generated review"}',
            'APPROVED',
            c_base_timestamp - NUMTODSINTERVAL(i + 3, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 2, 'DAY'),
            'reviewer-' || LPAD(i, 2, '0'),
            'Generated approval after manual review'
        );
    END LOOP;

    -- Inventory reservations and movements. Inventory rows are not updated so
    -- the audit trigger contributes exactly its 20 insert audit records.
    FOR i IN 1 .. c_row_count LOOP
        INSERT INTO inventory_reservations (
            reservation_id,
            inventory_id,
            order_id,
            quantity,
            status,
            expires_at,
            created_at,
            released_at
        ) VALUES (
            inventory_reservation_seq.NEXTVAL,
            v_inventory_ids(i),
            v_order_ids(i),
            v_order_quantities(i),
            'CONSUMED',
            c_base_timestamp - NUMTODSINTERVAL(25 + i, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(31 + i, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(30 + i, 'DAY')
        );

        INSERT INTO stock_movements (
            movement_id,
            inventory_id,
            movement_type,
            quantity,
            reference_type,
            reference_id,
            reason,
            performed_by,
            created_at
        ) VALUES (
            stock_movement_seq.NEXTVAL,
            v_inventory_ids(i),
            'SALE',
            v_order_quantities(i),
            'ORDER',
            v_order_ids(i),
            'Generated stock movement',
            'seed-loader',
            c_base_timestamp - NUMTODSINTERVAL(30 + i, 'DAY')
        );
    END LOOP;

    -- Warehouses and fulfillment.
    FOR i IN 1 .. c_row_count LOOP
        v_warehouse_ids(i) := warehouse_seq.NEXTVAL;
        INSERT INTO warehouses (
            warehouse_id,
            warehouse_code,
            warehouse_name,
            location,
            capacity,
            status,
            created_at,
            updated_at
        ) VALUES (
            v_warehouse_ids(i),
            'WH-' || LPAD(i, 3, '0'),
            'Warehouse ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            ('Name' || LPAD(i, 2, '0')) || ', ' || ('Name' || LPAD(i, 2, '0')),
            TRUNC((1000 + MOD(i * 37, (10000) - (1000)))),
            'ACTIVE',
            c_base_timestamp - NUMTODSINTERVAL(i * 5, 'DAY'),
            c_base_timestamp
        );

        v_shipment_ids(i) := shipment_seq.NEXTVAL;
        INSERT INTO shipments (
            shipment_id,
            order_id,
            warehouse_id,
            carrier_code,
            service_level,
            tracking_number,
            shipment_status,
            shipped_at,
            estimated_delivery_at,
            delivered_at,
            created_at,
            updated_at
        ) VALUES (
            v_shipment_ids(i),
            v_order_ids(i),
            v_warehouse_ids(i),
            CASE WHEN MOD(i, 2) = 0 THEN 'UPS' ELSE 'FEDEX' END,
            CASE WHEN MOD(i, 3) = 0 THEN 'EXPRESS' ELSE 'GROUND' END,
            'TRACK-' || LPAD(i, 6, '0') || '-' || LPAD(i, 4, '0'),
            'DELIVERED',
            c_base_timestamp - NUMTODSINTERVAL(i + 5, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 1, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 7, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        INSERT INTO shipment_items (
            shipment_item_id,
            shipment_id,
            order_item_id,
            product_id,
            quantity
        ) VALUES (
            shipment_item_seq.NEXTVAL,
            v_shipment_ids(i),
            v_order_item_ids(i),
            v_product_ids(i),
            v_order_quantities(i)
        );

        INSERT INTO carrier_events (
            carrier_event_id,
            shipment_id,
            event_code,
            event_description,
            event_location,
            event_time,
            received_at
        ) VALUES (
            carrier_event_seq.NEXTVAL,
            v_shipment_ids(i),
            'DELIVERED',
            'Generated successful delivery event',
            ('Name' || LPAD(i, 2, '0')) || ' Distribution Center',
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY') +
                NUMTODSINTERVAL(5, 'MINUTE')
        );
    END LOOP;

    -- Suppliers and procurement.
    FOR i IN 1 .. c_row_count LOOP
        v_supplier_ids(i) := supplier_seq.NEXTVAL;
        INSERT INTO suppliers (
            supplier_id,
            supplier_code,
            supplier_name,
            contact_name,
            contact_email,
            contact_phone,
            supplier_status,
            lead_time_days,
            payment_terms,
            created_at,
            updated_at
        ) VALUES (
            v_supplier_ids(i),
            'SUP-' || LPAD(i, 3, '0'),
            'Supplier ' || LPAD(i, 2, '0') || ' ' || ('Name' || LPAD(i, 2, '0')),
            ('Name' || LPAD(i, 2, '0')) || ' ' || ('Name' || LPAD(i, 2, '0')),
            'supplier' || LPAD(i, 2, '0') || '@example.test',
            '+1-555-' || LPAD(2000 + i, 4, '0'),
            'ACTIVE',
            TRUNC((1 + MOD(i * 37, (30) - (1)))),
            'NET ' || CASE WHEN MOD(i, 2) = 0 THEN '30' ELSE '45' END,
            c_base_timestamp - NUMTODSINTERVAL(i * 10, 'DAY'),
            c_base_timestamp
        );

        v_supplier_costs(i) := ROUND(v_product_prices(i) * 0.50, 2);
        v_supplier_product_ids(i) := supplier_product_seq.NEXTVAL;
        INSERT INTO supplier_products (
            supplier_product_id,
            supplier_id,
            product_id,
            supplier_sku,
            unit_cost,
            minimum_order_quantity,
            lead_time_days,
            active_flag,
            created_at,
            updated_at
        ) VALUES (
            v_supplier_product_ids(i),
            v_supplier_ids(i),
            v_product_ids(i),
            'SUPSKU-' || LPAD(i, 4, '0'),
            v_supplier_costs(i),
            5,
            TRUNC((1 + MOD(i * 37, (30) - (1)))),
            'Y',
            c_base_timestamp - NUMTODSINTERVAL(i * 5, 'DAY'),
            c_base_timestamp
        );

        v_purchase_order_ids(i) := purchase_order_seq.NEXTVAL;
        INSERT INTO purchase_orders (
            purchase_order_id,
            po_number,
            supplier_id,
            warehouse_id,
            purchase_order_status,
            order_date,
            expected_date,
            subtotal,
            tax_amount,
            shipping_amount,
            total_amount,
            created_by,
            approved_by,
            approved_at,
            created_at,
            updated_at
        ) VALUES (
            v_purchase_order_ids(i),
            'PO-SEED-' || LPAD(i, 4, '0'),
            v_supplier_ids(i),
            v_warehouse_ids(i),
            'PARTIALLY_RECEIVED',
            c_base_date - 20 - i,
            c_base_date + i,
            v_supplier_costs(i) * 10,
            ROUND(v_supplier_costs(i) * 10 * 0.08, 2),
            15,
            v_supplier_costs(i) * 10 +
                ROUND(v_supplier_costs(i) * 10 * 0.08, 2) + 15,
            'buyer-' || LPAD(i, 2, '0'),
            'approver-' || LPAD(i, 2, '0'),
            c_base_timestamp - NUMTODSINTERVAL(i + 15, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 20, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        v_purchase_order_item_ids(i) := purchase_order_item_seq.NEXTVAL;
        INSERT INTO purchase_order_items (
            purchase_order_item_id,
            purchase_order_id,
            supplier_product_id,
            product_id,
            ordered_quantity,
            received_quantity,
            unit_cost,
            line_total
        ) VALUES (
            v_purchase_order_item_ids(i),
            v_purchase_order_ids(i),
            v_supplier_product_ids(i),
            v_product_ids(i),
            10,
            5,
            v_supplier_costs(i),
            v_supplier_costs(i) * 10
        );

        INSERT INTO goods_receipts (
            goods_receipt_id,
            purchase_order_id,
            purchase_order_item_id,
            product_id,
            received_quantity,
            rejected_quantity,
            receipt_reference,
            received_by,
            received_at,
            notes
        ) VALUES (
            goods_receipt_seq.NEXTVAL,
            v_purchase_order_ids(i),
            v_purchase_order_item_ids(i),
            v_product_ids(i),
            5,
            0,
            'RECEIPT-' || LPAD(i, 4, '0'),
            'receiver-' || LPAD(i, 2, '0'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY'),
            'Generated partial receipt'
        );
    END LOOP;

    -- Returns.
    FOR i IN 1 .. c_row_count LOOP
        v_return_request_ids(i) := return_request_seq.NEXTVAL;
        INSERT INTO return_requests (
            return_request_id,
            order_id,
            customer_id,
            return_reason,
            return_status,
            authorization_code,
            customer_notes,
            requested_at,
            authorized_at,
            received_at,
            completed_at
        ) VALUES (
            v_return_request_ids(i),
            v_order_ids(i),
            v_customer_ids(i),
            CASE MOD(i, 6)
                WHEN 0 THEN 'DAMAGED'
                WHEN 1 THEN 'DEFECTIVE'
                WHEN 2 THEN 'WRONG_ITEM'
                WHEN 3 THEN 'NOT_AS_DESCRIBED'
                WHEN 4 THEN 'NO_LONGER_NEEDED'
                ELSE 'OTHER'
            END,
            'COMPLETED',
            'RMA-SEED-' || LPAD(i, 4, '0'),
            'Generated customer return request',
            c_base_timestamp - NUMTODSINTERVAL(i + 8, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 7, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i + 3, 'DAY'),
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );

        INSERT INTO return_items (
            return_item_id,
            return_request_id,
            order_item_id,
            product_id,
            quantity,
            item_condition,
            disposition,
            refund_amount
        ) VALUES (
            return_item_seq.NEXTVAL,
            v_return_request_ids(i),
            v_order_item_ids(i),
            v_product_ids(i),
            1,
            'Opened packaging; item in resalable condition',
            'RESTOCK',
            ROUND(v_product_prices(i) * 0.10, 2)
        );
    END LOOP;

    -- Application audit events.
    FOR i IN 1 .. c_row_count LOOP
        INSERT INTO audit_events (
            audit_event_id,
            event_type,
            entity_type,
            entity_id,
            actor,
            correlation_id,
            event_payload,
            source_ip,
            occurred_at
        ) VALUES (
            audit_event_seq.NEXTVAL,
            'ORDER_DELIVERED',
            'ORDER',
            TO_CHAR(v_order_ids(i), 'FM9999999990'),
            'seed-loader',
            'seed-correlation-' || LPAD(i, 3, '0'),
            '{"seed":true,"row":' || i || ',"orderId":' ||
                v_order_ids(i) || '}',
            '192.0.2.' || i,
            c_base_timestamp - NUMTODSINTERVAL(i, 'DAY')
        );
    END LOOP;

    DBMS_SESSION.CLEAR_IDENTIFIER;
    DBMS_OUTPUT.PUT_LINE(
        'Inserted the deterministic 20-row parity fixture.'
    );
EXCEPTION
    WHEN OTHERS THEN
        DBMS_SESSION.CLEAR_IDENTIFIER;
        RAISE;
END;
/

PROMPT Refreshing PRODUCT_SALES_MV

BEGIN
    DBMS_MVIEW.REFRESH('PRODUCT_SALES_MV', 'C');
END;
/

PROMPT Validating table and reporting row counts

DECLARE
    TYPE t_table_names IS TABLE OF VARCHAR2(30);
    v_table_names t_table_names := t_table_names(
        'AUDIT_EVENTS',
        'CARRIER_EVENTS',
        'CART_ITEMS',
        'CATEGORIES',
        'COUNTRIES',
        'COUPONS',
        'CUSTOMER_ADDRESSES',
        'CUSTOMER_PREFERENCES',
        'CUSTOMERS',
        'DEPARTMENTS',
        'EMPLOYEES',
        'FRAUD_REVIEW_QUEUE',
        'GOODS_RECEIPTS',
        'INVENTORY',
        'INVENTORY_AUDIT_LOG',
        'INVENTORY_RESERVATIONS',
        'JOBS',
        'LOCATIONS',
        'LOYALTY_ACCOUNTS',
        'LOYALTY_TRANSACTIONS',
        'ORDER_ITEMS',
        'ORDER_STATUS_HISTORY',
        'ORDERS',
        'PAYMENT_ATTEMPTS',
        'PAYMENTS',
        'PRICE_LIST_ITEMS',
        'PRICE_LISTS',
        'PRODUCT_ATTRIBUTE_VALUES',
        'PRODUCT_ATTRIBUTES',
        'PRODUCT_BUNDLE_ITEMS',
        'PRODUCT_BUNDLES',
        'PRODUCT_IMAGES',
        'PRODUCTS',
        'PROMOTION_RULES',
        'PROMOTIONS',
        'PURCHASE_ORDER_ITEMS',
        'PURCHASE_ORDERS',
        'REFUNDS',
        'REGIONS',
        'RETURN_ITEMS',
        'RETURN_REQUESTS',
        'SHIPMENT_ITEMS',
        'SHIPMENTS',
        'SHOPPING_CARTS',
        'STOCK_MOVEMENTS',
        'SUPPLIER_PRODUCTS',
        'SUPPLIERS',
        'WAREHOUSES'
    );
    v_count NUMBER;
    v_failures NUMBER := 0;
BEGIN
    FOR i IN 1 .. v_table_names.COUNT LOOP
        EXECUTE IMMEDIATE
            'SELECT COUNT(*) FROM ' || DBMS_ASSERT.SQL_OBJECT_NAME(v_table_names(i))
            INTO v_count;
        DBMS_OUTPUT.PUT_LINE(
            RPAD(v_table_names(i), 32) || TO_CHAR(v_count, 'FM9999990')
        );
        IF v_count <> 20 THEN
            v_failures := v_failures + 1;
        END IF;
    END LOOP;

    SELECT COUNT(*) INTO v_count FROM customer_lifetime_value_v;
    DBMS_OUTPUT.PUT_LINE(
        RPAD('CUSTOMER_LIFETIME_VALUE_V', 32) || TO_CHAR(v_count, 'FM9999990')
    );
    IF v_count <> 20 THEN
        v_failures := v_failures + 1;
    END IF;

    SELECT COUNT(*) INTO v_count FROM product_sales_mv;
    DBMS_OUTPUT.PUT_LINE(
        RPAD('PRODUCT_SALES_MV', 32) || TO_CHAR(v_count, 'FM9999990')
    );
    IF v_count <> 20 THEN
        v_failures := v_failures + 1;
    END IF;

    IF v_failures > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20805,
            v_failures || ' objects did not contain exactly 20 rows'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Validation passed: every table and reporting object contains 20 rows.'
    );
END;
/

COMMIT;

PROMPT ============================================================
PROMPT Oracle ECOMM deterministic parity data completed successfully
PROMPT ============================================================
