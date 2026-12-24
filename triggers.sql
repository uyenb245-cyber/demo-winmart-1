-- T2: chặn tồn âm
CREATE OR REPLACE FUNCTION f_stock_check() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.quantity < 0 THEN RAISE EXCEPTION 'Không đủ tồn trong lô này'; END IF;
  RETURN NEW;
END $$;
CREATE OR REPLACE TRIGGER trg_stock_check BEFORE INSERT OR UPDATE ON stock FOR EACH ROW EXECUTE FUNCTION f_stock_check();

-- T1: bán hàng, trừ tồn đúng lô
CREATE OR REPLACE FUNCTION f_sale_deduct() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE loc int;
BEGIN
  IF (SELECT expiry_date < CURRENT_DATE FROM batch WHERE batch_id=NEW.batch_id) THEN RAISE EXCEPTION 'Lô đã hết hạn, không được bán'; END IF;
  SELECT location_id INTO loc FROM sales_invoice WHERE invoice_id=NEW.invoice_id;
  UPDATE stock SET quantity=quantity-NEW.quantity WHERE location_id=loc AND batch_id=NEW.batch_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cửa hàng không có lô này'; END IF;
  INSERT INTO inventory_txn(location_id,batch_id,qty_change,txn_type,ref_table,ref_id)
  VALUES(loc,NEW.batch_id,-NEW.quantity,'SALE','sales_invoice',NEW.invoice_id);
  RETURN NEW;
END $$;
CREATE OR REPLACE TRIGGER trg_sale_deduct AFTER INSERT ON sales_invoice_line FOR EACH ROW EXECUTE FUNCTION f_sale_deduct();

-- T3: chạm ngưỡng thì tạo yêu cầu DRAFT (index uq_repl_req_open chống trùng)
CREATE OR REPLACE FUNCTION f_reorder() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE pid int; usable numeric; p stock_policy%ROWTYPE;
BEGIN
  IF (SELECT type FROM location WHERE location_id=NEW.location_id)<>'STORE' THEN RETURN NULL; END IF;
  SELECT product_id INTO pid FROM batch WHERE batch_id=NEW.batch_id;
  SELECT * INTO p FROM stock_policy WHERE location_id=NEW.location_id AND product_id=pid;
  IF NOT FOUND THEN RETURN NULL; END IF;
  SELECT COALESCE(SUM(s.quantity),0) INTO usable FROM stock s JOIN batch b USING(batch_id)
   WHERE s.location_id=NEW.location_id AND b.product_id=pid AND b.expiry_date>=CURRENT_DATE;
  IF usable<=p.reorder_point AND p.max_qty>usable THEN
    INSERT INTO replenishment_request(location_id,product_id,suggested_qty,status)
    VALUES(NEW.location_id,pid,p.max_qty-usable,'DRAFT')
    ON CONFLICT (location_id,product_id) WHERE status IN ('DRAFT','APPROVED','SHIPPED') DO NOTHING;
  END IF;
  RETURN NULL;
END $$;
CREATE OR REPLACE TRIGGER trg_reorder AFTER UPDATE OF quantity ON stock FOR EACH ROW WHEN (NEW.quantity<OLD.quantity) EXECUTE FUNCTION f_reorder();

-- T4, T5: chỉ cho PICKING -> SHIPPED -> RECEIVED, chỉ chạy khi trạng thái đổi
CREATE OR REPLACE FUNCTION f_transfer() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r record;
BEGIN
  IF OLD.status='PICKING' AND NEW.status='SHIPPED' THEN
    FOR r IN SELECT * FROM transfer_line WHERE transfer_id=NEW.transfer_id LOOP
      UPDATE stock SET quantity=quantity-r.qty_shipped WHERE location_id=NEW.from_location_id AND batch_id=r.batch_id;
      INSERT INTO inventory_txn(location_id,batch_id,qty_change,txn_type,ref_table,ref_id)
      VALUES(NEW.from_location_id,r.batch_id,-r.qty_shipped,'TRANSFER_OUT','transfer',NEW.transfer_id);
    END LOOP;
    NEW.shipped_at=now();
    UPDATE replenishment_request SET status='SHIPPED' WHERE request_id=NEW.request_id;
  ELSIF OLD.status='SHIPPED' AND NEW.status='RECEIVED' THEN
    IF EXISTS(SELECT 1 FROM transfer_line WHERE transfer_id=NEW.transfer_id AND qty_received>qty_shipped) THEN
      RAISE EXCEPTION 'Số thực nhận lớn hơn số đã xuất'; END IF;
    FOR r IN SELECT * FROM transfer_line WHERE transfer_id=NEW.transfer_id AND qty_received>0 LOOP
      INSERT INTO stock VALUES(NEW.to_location_id,r.batch_id,r.qty_received)
      ON CONFLICT (location_id,batch_id) DO UPDATE SET quantity=stock.quantity+EXCLUDED.quantity;
      INSERT INTO inventory_txn(location_id,batch_id,qty_change,txn_type,ref_table,ref_id)
      VALUES(NEW.to_location_id,r.batch_id,r.qty_received,'TRANSFER_IN','transfer',NEW.transfer_id);
    END LOOP;
    NEW.received_at=now();
    UPDATE replenishment_request SET status='CLOSED' WHERE request_id=NEW.request_id;
  ELSE RAISE EXCEPTION 'Không thể chuyển phiếu từ % sang %',OLD.status,NEW.status;
  END IF;
  RETURN NEW;
END $$;
CREATE OR REPLACE TRIGGER trg_transfer BEFORE UPDATE OF status ON transfer FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION f_transfer();
