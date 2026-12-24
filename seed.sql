-- =========================================================
-- WinMart Hanoi Inventory Management System (YC 5)
-- File: seed_v2.sql (Dong bo tu YC2_sample_data.xlsx cua Phuong)
-- Chay SAU schema.sql va TRUOC triggers.sql
-- =========================================================

BEGIN;

-- 1. category (5)
INSERT INTO category (name) VALUES
    ('Sữa và chế phẩm'),
    ('Rau củ quả'),
    ('Thịt, trứng'),
    ('Hàng khô, đồ uống'),
    ('Hóa mỹ phẩm')
ON CONFLICT (name) DO NOTHING;

-- 2. supplier (5)
INSERT INTO supplier (name, phone, lead_time_days) VALUES
    ('NCC Sữa (giả định)', '900000001', 3),
    ('NCC Rau (giả định)', '900000002', 1),
    ('NCC Thực phẩm tươi (giả định)', '900000003', 1),
    ('NCC Hàng khô (giả định)', '900000004', 5),
    ('NCC Hóa mỹ phẩm (giả định)', '900000005', 7);

-- 3. product (22)
INSERT INTO product (sku, name, unit, price, category_id, supplier_id, is_fresh)
SELECT v.sku, v.name, v.unit, v.price, c.category_id, s.supplier_id, v.is_fresh
FROM (VALUES
    ('SUA001', 'Sữa tươi 1L', 'hộp', 35000.00, 'SUA', 'NCC01', TRUE),
    ('SUA002', 'Sữa chua lốc 4', 'lốc', 28000.00, 'SUA', 'NCC01', TRUE),
    ('SUA003', 'Phô mai lát 200g', 'gói', 55000.00, 'SUA', 'NCC01', TRUE),
    ('RAU001', 'Rau muống 500g', 'bó', 15000.00, 'RAU', 'NCC02', TRUE),
    ('RAU002', 'Cà chua 500g', 'túi', 18000.00, 'RAU', 'NCC02', TRUE),
    ('RAU003', 'Khoai tây 1kg', 'túi', 30000.00, 'RAU', 'NCC02', TRUE),
    ('RAU004', 'Táo 1kg', 'túi', 65000.00, 'RAU', 'NCC02', TRUE),
    ('TP001', 'Thịt heo ba chỉ 500g', 'khay', 80000.00, 'TP', 'NCC03', TRUE),
    ('TP002', 'Ức gà 500g', 'khay', 55000.00, 'TP', 'NCC03', TRUE),
    ('TP003', 'Trứng gà hộp 10', 'hộp', 32000.00, 'TP', 'NCC03', TRUE),
    ('TP004', 'Cá basa phi lê 500g', 'khay', 45000.00, 'TP', 'NCC03', TRUE),
    ('KHO001', 'Gạo thơm 5kg', 'túi', 120000.00, 'KHO', 'NCC04', FALSE),
    ('KHO002', 'Mì gói (thùng 30)', 'thùng', 115000.00, 'KHO', 'NCC04', FALSE),
    ('KHO003', 'Dầu ăn 1L', 'chai', 52000.00, 'KHO', 'NCC04', FALSE),
    ('KHO004', 'Nước mắm 500ml', 'chai', 38000.00, 'KHO', 'NCC04', FALSE),
    ('KHO005', 'Đường 1kg', 'túi', 27000.00, 'KHO', 'NCC04', FALSE),
    ('KHO006', 'Nước suối 1.5L', 'chai', 10000.00, 'KHO', 'NCC04', FALSE),
    ('HMP001', 'Nước rửa chén 750g', 'chai', 30000.00, 'HMP', 'NCC05', FALSE),
    ('HMP002', 'Bột giặt 3kg', 'túi', 135000.00, 'HMP', 'NCC05', FALSE),
    ('HMP003', 'Dầu gội 650ml', 'chai', 140000.00, 'HMP', 'NCC05', FALSE),
    ('HMP004', 'Kem đánh răng 200g', 'tuýp', 35000.00, 'HMP', 'NCC05', FALSE),
    ('HMP005', 'Giấy vệ sinh 10 cuộn', 'lốc', 75000.00, 'HMP', 'NCC05', FALSE)
) AS v(sku, name, unit, price, cat_code, sup_code, is_fresh)
JOIN category c ON c.name = CASE v.cat_code
    WHEN 'SUA' THEN 'Sữa và chế phẩm'
    WHEN 'RAU' THEN 'Rau củ quả'
    WHEN 'TP' THEN 'Thịt, trứng'
    WHEN 'KHO' THEN 'Hàng khô, đồ uống'
    WHEN 'HMP' THEN 'Hóa mỹ phẩm'
END
JOIN supplier s ON s.name = CASE v.sup_code
    WHEN 'NCC01' THEN 'NCC Sữa (giả định)'
    WHEN 'NCC02' THEN 'NCC Rau (giả định)'
    WHEN 'NCC03' THEN 'NCC Thực phẩm tươi (giả định)'
    WHEN 'NCC04' THEN 'NCC Hàng khô (giả định)'
    WHEN 'NCC05' THEN 'NCC Hóa mỹ phẩm (giả định)'
END
ON CONFLICT (sku) DO NOTHING;

-- 4. location (4)
INSERT INTO location (code, name, type, address) VALUES
    ('DC01', 'Kho trung tâm Hà Nội', 'DC', 'Long Biên (giả định)'),
    ('ST01', 'WinMart Cầu Giấy', 'STORE', 'Cầu Giấy'),
    ('ST02', 'WinMart+ Thanh Xuân', 'STORE', 'Thanh Xuân'),
    ('ST03', 'WinMart+ Hà Đông', 'STORE', 'Hà Đông')
ON CONFLICT (code) DO NOTHING;

-- 5. employee (7)
INSERT INTO employee (name, role, location_id)
SELECT v.name, v.role, l.location_id
FROM (VALUES
    ('Thu ngân ST01', 'CASHIER', 'ST01'),
    ('Quản lý ST01', 'STORE_MANAGER', 'ST01'),
    ('Thu ngân ST02', 'CASHIER', 'ST02'),
    ('Quản lý ST02', 'STORE_MANAGER', 'ST02'),
    ('Thu ngân ST03', 'CASHIER', 'ST03'),
    ('Quản lý ST03', 'STORE_MANAGER', 'ST03'),
    ('Nhân viên kho DC01', 'WAREHOUSE', 'DC01')
) AS v(name, role, loc_code)
JOIN location l ON l.code = v.loc_code;

-- 6. stock_policy (66)
INSERT INTO stock_policy (location_id, product_id, safety_stock, reorder_point, max_qty)
SELECT l.location_id, p.product_id, v.safety_stock, v.reorder_point, v.max_qty
FROM (VALUES
    ('ST01', 'SUA001', 15.00, 55.00, 150.00),
    ('ST02', 'SUA001', 12.00, 44.00, 120.00),
    ('ST03', 'SUA001', 9.00, 33.00, 90.00),
    ('ST01', 'SUA002', 10.00, 40.00, 100.00),
    ('ST02', 'SUA002', 8.00, 32.00, 80.00),
    ('ST03', 'SUA002', 6.00, 24.00, 60.00),
    ('ST01', 'SUA003', 5.00, 15.00, 40.00),
    ('ST02', 'SUA003', 4.00, 12.00, 32.00),
    ('ST03', 'SUA003', 3.00, 9.00, 24.00),
    ('ST01', 'RAU001', 4.00, 16.00, 50.00),
    ('ST02', 'RAU001', 3.00, 13.00, 40.00),
    ('ST03', 'RAU001', 2.00, 9.00, 30.00),
    ('ST01', 'RAU002', 5.00, 15.00, 45.00),
    ('ST02', 'RAU002', 4.00, 12.00, 36.00),
    ('ST03', 'RAU002', 3.00, 9.00, 27.00),
    ('ST01', 'RAU003', 5.00, 13.00, 40.00),
    ('ST02', 'RAU003', 4.00, 10.00, 32.00),
    ('ST03', 'RAU003', 3.00, 8.00, 24.00),
    ('ST01', 'RAU004', 4.00, 10.00, 30.00),
    ('ST02', 'RAU004', 3.00, 8.00, 24.00),
    ('ST03', 'RAU004', 2.00, 6.00, 18.00),
    ('ST01', 'TP001', 5.00, 15.00, 60.00),
    ('ST02', 'TP001', 4.00, 12.00, 48.00),
    ('ST03', 'TP001', 3.00, 9.00, 36.00),
    ('ST01', 'TP002', 5.00, 13.00, 40.00),
    ('ST02', 'TP002', 4.00, 10.00, 32.00),
    ('ST03', 'TP002', 3.00, 8.00, 24.00),
    ('ST01', 'TP003', 10.00, 25.00, 80.00),
    ('ST02', 'TP003', 8.00, 20.00, 64.00),
    ('ST03', 'TP003', 6.00, 15.00, 48.00),
    ('ST01', 'TP004', 4.00, 10.00, 30.00),
    ('ST02', 'TP004', 3.00, 8.00, 24.00),
    ('ST03', 'TP004', 2.00, 6.00, 18.00),
    ('ST01', 'KHO001', 6.00, 18.00, 50.00),
    ('ST02', 'KHO001', 5.00, 15.00, 40.00),
    ('ST03', 'KHO001', 4.00, 12.00, 30.00),
    ('ST01', 'KHO002', 5.00, 15.00, 40.00),
    ('ST02', 'KHO002', 4.00, 12.00, 32.00),
    ('ST03', 'KHO002', 3.00, 9.00, 24.00),
    ('ST01', 'KHO003', 8.00, 24.00, 60.00),
    ('ST02', 'KHO003', 6.00, 18.00, 48.00),
    ('ST03', 'KHO003', 5.00, 15.00, 36.00),
    ('ST01', 'KHO004', 5.00, 15.00, 40.00),
    ('ST02', 'KHO004', 4.00, 12.00, 32.00),
    ('ST03', 'KHO004', 3.00, 9.00, 24.00),
    ('ST01', 'KHO005', 6.00, 20.00, 50.00),
    ('ST02', 'KHO005', 5.00, 17.00, 40.00),
    ('ST03', 'KHO005', 4.00, 12.00, 30.00),
    ('ST01', 'KHO006', 20.00, 80.00, 200.00),
    ('ST02', 'KHO006', 16.00, 64.00, 160.00),
    ('ST03', 'KHO006', 12.00, 48.00, 120.00),
    ('ST01', 'HMP001', 5.00, 15.00, 40.00),
    ('ST02', 'HMP001', 4.00, 12.00, 32.00),
    ('ST03', 'HMP001', 3.00, 9.00, 24.00),
    ('ST01', 'HMP002', 4.00, 10.00, 25.00),
    ('ST02', 'HMP002', 3.00, 7.00, 20.00),
    ('ST03', 'HMP002', 2.00, 6.00, 15.00),
    ('ST01', 'HMP003', 3.00, 9.00, 25.00),
    ('ST02', 'HMP003', 2.00, 6.00, 20.00),
    ('ST03', 'HMP003', 2.00, 6.00, 15.00),
    ('ST01', 'HMP004', 5.00, 17.00, 40.00),
    ('ST02', 'HMP004', 4.00, 14.00, 32.00),
    ('ST03', 'HMP004', 3.00, 11.00, 24.00),
    ('ST01', 'HMP005', 6.00, 20.00, 50.00),
    ('ST02', 'HMP005', 5.00, 17.00, 40.00),
    ('ST03', 'HMP005', 4.00, 12.00, 30.00)
) AS v(loc_code, sku, safety_stock, reorder_point, max_qty)
JOIN location l ON l.code = v.loc_code
JOIN product p ON p.sku = v.sku
ON CONFLICT (location_id, product_id) DO NOTHING;

-- 7. batch (49)
INSERT INTO batch (product_id, batch_no, expiry_date, received_date)
SELECT p.product_id, v.batch_no, CURRENT_DATE + v.exp_days, CURRENT_DATE - v.rec_days
FROM (VALUES
    ('SUA001', 'SUA001-L01', 12, 3),
    ('SUA001', 'SUA001-L02', 20, 1),
    ('SUA001', 'SUA001-L03', 30, 0),
    ('SUA002', 'SUA002-L01', 12, 3),
    ('SUA002', 'SUA002-L02', 30, 1),
    ('SUA003', 'SUA003-L01', 12, 3),
    ('SUA003', 'SUA003-L02', 30, 1),
    ('RAU001', 'RAU001-L01', 4, 3),
    ('RAU001', 'RAU001-L02', 7, 1),
    ('RAU002', 'RAU002-L01', 4, 3),
    ('RAU002', 'RAU002-L02', 7, 1),
    ('RAU003', 'RAU003-L01', 4, 3),
    ('RAU003', 'RAU003-L02', 7, 1),
    ('RAU004', 'RAU004-L01', 4, 3),
    ('RAU004', 'RAU004-L02', 7, 1),
    ('TP001', 'TP001-L01', 4, 3),
    ('TP001', 'TP001-L02', 7, 1),
    ('TP002', 'TP002-L01', 4, 3),
    ('TP002', 'TP002-L02', 7, 1),
    ('TP003', 'TP003-L01', 4, 3),
    ('TP003', 'TP003-L02', 7, 1),
    ('TP004', 'TP004-L01', 4, 3),
    ('TP004', 'TP004-L02', 7, 1),
    ('KHO001', 'KHO001-L01', 180, 3),
    ('KHO001', 'KHO001-L02', 365, 1),
    ('KHO002', 'KHO002-L01', 180, 3),
    ('KHO002', 'KHO002-L02', 365, 1),
    ('KHO003', 'KHO003-L01', 180, 3),
    ('KHO003', 'KHO003-L02', 365, 1),
    ('KHO004', 'KHO004-L01', 180, 3),
    ('KHO004', 'KHO004-L02', 365, 1),
    ('KHO005', 'KHO005-L01', 180, 3),
    ('KHO005', 'KHO005-L02', 365, 1),
    ('KHO006', 'KHO006-L01', 180, 3),
    ('KHO006', 'KHO006-L02', 365, 1),
    ('HMP001', 'HMP001-L01', 180, 3),
    ('HMP001', 'HMP001-L02', 365, 1),
    ('HMP002', 'HMP002-L01', 180, 3),
    ('HMP002', 'HMP002-L02', 365, 1),
    ('HMP003', 'HMP003-L01', 180, 3),
    ('HMP003', 'HMP003-L02', 365, 1),
    ('HMP004', 'HMP004-L01', 180, 3),
    ('HMP004', 'HMP004-L02', 365, 1),
    ('HMP005', 'HMP005-L01', 180, 3),
    ('HMP005', 'HMP005-L02', 365, 1),
    ('SUA002', 'SUA002-HH', -1, 10),
    ('SUA003', 'SUA003-CH', 5, 10),
    ('TP003', 'TP003-CH', 3, 10),
    ('RAU002', 'RAU002-CH', 2, 10)
) AS v(sku, batch_no, exp_days, rec_days)
JOIN product p ON p.sku = v.sku
ON CONFLICT (product_id, batch_no) DO NOTHING;

-- 8. stock (92)
INSERT INTO stock (location_id, batch_id, quantity)
SELECT l.location_id, b.batch_id, v.quantity
FROM (VALUES
    ('ST01', 'SUA001', 'SUA001-L01', 56.00),
    ('ST02', 'SUA001', 'SUA001-L01', 74.00),
    ('ST03', 'SUA001', 'SUA001-L01', 56.00),
    ('DC01', 'SUA001', 'SUA001-L02', 60.00),
    ('DC01', 'SUA001', 'SUA001-L03', 120.00),
    ('ST01', 'SUA002', 'SUA002-L01', 64.00),
    ('ST02', 'SUA002', 'SUA002-L01', 51.00),
    ('ST03', 'SUA002', 'SUA002-L01', 38.00),
    ('DC01', 'SUA002', 'SUA002-L02', 400.00),
    ('ST01', 'SUA003', 'SUA003-L01', 25.00),
    ('ST02', 'SUA003', 'SUA003-L01', 20.00),
    ('ST03', 'SUA003', 'SUA003-L01', 15.00),
    ('DC01', 'SUA003', 'SUA003-L02', 160.00),
    ('ST01', 'RAU001', 'RAU001-L01', 17.00),
    ('ST02', 'RAU001', 'RAU001-L01', 24.00),
    ('ST03', 'RAU001', 'RAU001-L01', 17.00),
    ('ST01', 'RAU002', 'RAU002-L01', 27.00),
    ('ST02', 'RAU002', 'RAU002-L01', 22.00),
    ('ST03', 'RAU002', 'RAU002-L01', 16.00),
    ('DC01', 'RAU002', 'RAU002-L02', 180.00),
    ('ST01', 'RAU003', 'RAU003-L01', 24.00),
    ('ST02', 'RAU003', 'RAU003-L01', 19.00),
    ('ST03', 'RAU003', 'RAU003-L01', 14.00),
    ('DC01', 'RAU003', 'RAU003-L02', 160.00),
    ('ST01', 'RAU004', 'RAU004-L01', 18.00),
    ('ST02', 'RAU004', 'RAU004-L01', 14.00),
    ('ST03', 'RAU004', 'RAU004-L01', 11.00),
    ('DC01', 'RAU004', 'RAU004-L02', 120.00),
    ('ST01', 'TP001', 'TP001-L01', 16.00),
    ('ST02', 'TP001', 'TP001-L01', 26.00),
    ('ST03', 'TP001', 'TP001-L01', 20.00),
    ('DC01', 'TP001', 'TP001-L02', 10.00),
    ('ST01', 'TP002', 'TP002-L01', 24.00),
    ('ST02', 'TP002', 'TP002-L01', 19.00),
    ('ST03', 'TP002', 'TP002-L01', 14.00),
    ('DC01', 'TP002', 'TP002-L02', 160.00),
    ('ST01', 'TP003', 'TP003-L01', 47.00),
    ('ST02', 'TP003', 'TP003-L01', 38.00),
    ('ST03', 'TP003', 'TP003-L01', 28.00),
    ('DC01', 'TP003', 'TP003-L02', 320.00),
    ('ST01', 'TP004', 'TP004-L01', 18.00),
    ('ST02', 'TP004', 'TP004-L01', 14.00),
    ('ST03', 'TP004', 'TP004-L01', 11.00),
    ('DC01', 'TP004', 'TP004-L02', 120.00),
    ('ST01', 'KHO001', 'KHO001-L01', 31.00),
    ('ST02', 'KHO001', 'KHO001-L01', 25.00),
    ('ST03', 'KHO001', 'KHO001-L01', 19.00),
    ('DC01', 'KHO001', 'KHO001-L02', 200.00),
    ('ST01', 'KHO002', 'KHO002-L01', 25.00),
    ('ST02', 'KHO002', 'KHO002-L01', 20.00),
    ('ST03', 'KHO002', 'KHO002-L01', 15.00),
    ('DC01', 'KHO002', 'KHO002-L02', 160.00),
    ('ST01', 'KHO003', 'KHO003-L01', 38.00),
    ('ST02', 'KHO003', 'KHO003-L01', 30.00),
    ('ST03', 'KHO003', 'KHO003-L01', 23.00),
    ('DC01', 'KHO003', 'KHO003-L02', 240.00),
    ('ST01', 'KHO004', 'KHO004-L01', 25.00),
    ('ST02', 'KHO004', 'KHO004-L01', 20.00),
    ('ST03', 'KHO004', 'KHO004-L01', 15.00),
    ('DC01', 'KHO004', 'KHO004-L02', 160.00),
    ('ST01', 'KHO005', 'KHO005-L01', 32.00),
    ('ST02', 'KHO005', 'KHO005-L01', 26.00),
    ('ST03', 'KHO005', 'KHO005-L01', 19.00),
    ('DC01', 'KHO005', 'KHO005-L02', 200.00),
    ('ST01', 'KHO006', 'KHO006-L01', 128.00),
    ('ST02', 'KHO006', 'KHO006-L01', 102.00),
    ('ST03', 'KHO006', 'KHO006-L01', 77.00),
    ('DC01', 'KHO006', 'KHO006-L02', 800.00),
    ('ST01', 'HMP001', 'HMP001-L01', 25.00),
    ('ST02', 'HMP001', 'HMP001-L01', 20.00),
    ('ST03', 'HMP001', 'HMP001-L01', 15.00),
    ('DC01', 'HMP001', 'HMP001-L02', 160.00),
    ('ST01', 'HMP002', 'HMP002-L01', 16.00),
    ('ST02', 'HMP002', 'HMP002-L01', 12.00),
    ('ST03', 'HMP002', 'HMP002-L01', 10.00),
    ('DC01', 'HMP002', 'HMP002-L02', 100.00),
    ('ST01', 'HMP003', 'HMP003-L01', 15.00),
    ('ST02', 'HMP003', 'HMP003-L01', 12.00),
    ('ST03', 'HMP003', 'HMP003-L01', 10.00),
    ('DC01', 'HMP003', 'HMP003-L02', 100.00),
    ('ST01', 'HMP004', 'HMP004-L01', 26.00),
    ('ST02', 'HMP004', 'HMP004-L01', 21.00),
    ('ST03', 'HMP004', 'HMP004-L01', 16.00),
    ('DC01', 'HMP004', 'HMP004-L02', 160.00),
    ('ST01', 'HMP005', 'HMP005-L01', 32.00),
    ('ST02', 'HMP005', 'HMP005-L01', 26.00),
    ('ST03', 'HMP005', 'HMP005-L01', 19.00),
    ('DC01', 'HMP005', 'HMP005-L02', 200.00),
    ('ST01', 'SUA002', 'SUA002-HH', 5.00),
    ('ST01', 'SUA003', 'SUA003-CH', 4.00),
    ('ST02', 'TP003', 'TP003-CH', 6.00),
    ('ST03', 'RAU002', 'RAU002-CH', 5.00)
) AS v(loc_code, sku, batch_no, quantity)
JOIN location l ON l.code = v.loc_code
JOIN product p ON p.sku = v.sku
JOIN batch b ON b.product_id = p.product_id AND b.batch_no = v.batch_no
ON CONFLICT (location_id, batch_id) DO NOTHING;

COMMIT;
