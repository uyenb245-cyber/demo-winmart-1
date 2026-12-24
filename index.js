const fs = require('fs'), path = require('path');
const { Pool, types } = require('pg');
types.setTypeParser(1700, Number);
types.setTypeParser(1082, v => v);
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 3 });
const sql = f => fs.readFileSync(path.join(process.cwd(), 'db', f), 'utf8');
const fail = m => { throw Object.assign(new Error(m), { code: 'P0001' }); };
const num = v => { const n = Number(v); if (!Number.isInteger(n) || n < 0 || n > 100000) fail('Số lượng phải là số nguyên không âm'); return n; };

const QUERIES = {
  locations: `SELECT * FROM location ORDER BY code`,
  stock: `SELECT s.location_id, b.product_id, b.batch_id, p.sku, p.name, b.batch_no, b.expiry_date, b.expiry_date-CURRENT_DATE AS days,
    s.quantity, sp.reorder_point, SUM(s.quantity) FILTER (WHERE b.expiry_date>=CURRENT_DATE) OVER (PARTITION BY s.location_id,b.product_id) AS usable
    FROM stock s JOIN batch b USING(batch_id) JOIN product p USING(product_id)
    LEFT JOIN stock_policy sp ON sp.location_id=s.location_id AND sp.product_id=b.product_id ORDER BY p.sku,b.expiry_date`,
  requests: `SELECT r.*, l.name AS store, p.sku, p.name, t.transfer_id, t.status AS transfer_status,
    (SELECT SUM(qty_shipped) FROM transfer_line x WHERE x.transfer_id=t.transfer_id) AS picked
    FROM replenishment_request r JOIN location l USING(location_id) JOIN product p USING(product_id)
    LEFT JOIN transfer t USING(request_id) ORDER BY r.request_id DESC`,
  history: `SELECT to_char(x.txn_time,'DD/MM HH24:MI:SS') AS time, l.code, p.sku, b.batch_no, x.qty_change, x.txn_type
    FROM inventory_txn x JOIN location l USING(location_id) JOIN batch b USING(batch_id) JOIN product p USING(product_id) ORDER BY x.txn_id DESC LIMIT 100`,
  orders: `SELECT o.po_id, p.sku, p.name, o.qty, s.name AS supplier, o.status FROM purchase_order o JOIN product p USING(product_id) JOIN supplier s ON s.supplier_id=o.supplier_id ORDER BY po_id DESC`,
  top: `SELECT p.sku, p.name, SUM(x.quantity) AS sold FROM sales_invoice_line x JOIN batch b USING(batch_id) JOIN product p USING(product_id) GROUP BY 1,2 ORDER BY 3 DESC LIMIT 10`
};

const ACTIONS = {
  async sell(db, d) {
    const qty = num(d.qty); if (!qty) fail('Nhập số lượng lớn hơn 0');
    const inv = await db.query(`INSERT INTO sales_invoice(location_id,cashier_id)
      SELECT location_id,employee_id FROM employee WHERE location_id=$1 AND role='CASHIER' LIMIT 1 RETURNING invoice_id`, [d.location_id]);
    if (!inv.rowCount) fail('Cửa hàng chưa có thu ngân');
    const line = await db.query(`INSERT INTO sales_invoice_line(invoice_id,batch_id,quantity,unit_price)
      SELECT $1,b.batch_id,$3,p.price FROM batch b JOIN product p USING(product_id) WHERE b.batch_id=$2`, [inv.rows[0].invoice_id, d.batch_id, qty]);
    if (!line.rowCount) fail('Không tìm thấy lô');
    return 'Đã bán ' + qty;
  },
  async decide(db, d) {
    const qty = d.approve ? num(d.qty) : null; if (qty === 0) fail('Số duyệt phải lớn hơn 0');
    const r = await db.query(`UPDATE replenishment_request SET status=$2, approved_qty=$3, approved_at=now(),
      approved_by=(SELECT employee_id FROM employee e WHERE e.location_id=replenishment_request.location_id AND role='STORE_MANAGER' LIMIT 1)
      WHERE request_id=$1 AND status='DRAFT'`, [d.id, d.approve ? 'APPROVED' : 'REJECTED', qty]);
    if (!r.rowCount) fail('Yêu cầu đã được xử lý');
    return d.approve ? 'Đã duyệt' : 'Đã từ chối';
  },
  async pick(db, d) {
    const { rows: [r] } = await db.query(`SELECT r.*, p.supplier_id FROM replenishment_request r JOIN product p USING(product_id)
      WHERE request_id=$1 AND status='APPROVED' AND NOT EXISTS(SELECT 1 FROM transfer t WHERE t.request_id=r.request_id) FOR UPDATE OF r`, [d.id]);
    if (!r) fail('Yêu cầu không còn chờ soạn');
    const dc = (await db.query(`SELECT location_id FROM location WHERE type='DC' LIMIT 1`)).rows[0].location_id;
    const { rows } = await db.query(`SELECT b.batch_id, s.quantity - COALESCE((SELECT SUM(x.qty_shipped) FROM transfer_line x JOIN transfer t USING(transfer_id)
      WHERE t.status='PICKING' AND x.batch_id=b.batch_id),0) AS free FROM stock s JOIN batch b USING(batch_id)
      WHERE s.location_id=$1 AND b.product_id=$2 AND b.expiry_date>=CURRENT_DATE ORDER BY b.expiry_date,b.batch_id`, [dc, r.product_id]);
    let need = r.approved_qty, tid;
    for (const b of rows) {
      const q = Math.min(need, b.free); if (q <= 0) continue;
      tid ||= (await db.query(`INSERT INTO transfer(request_id,from_location_id,to_location_id,status) VALUES($1,$2,$3,'PICKING') RETURNING transfer_id`, [r.request_id, dc, r.location_id])).rows[0].transfer_id;
      await db.query(`INSERT INTO transfer_line(transfer_id,batch_id,qty_shipped) VALUES($1,$2,$3)`, [tid, b.batch_id, q]);
      need -= q;
    }
    if (need > 0) await db.query(`INSERT INTO purchase_order(request_id,supplier_id,product_id,qty,status) VALUES($1,$2,$3,$4,'CREATED')`, [r.request_id, r.supplier_id, r.product_id, need]);
    if (!tid) { await db.query(`UPDATE replenishment_request SET status='CANCELLED' WHERE request_id=$1`, [r.request_id]); return 'Kho hết hàng: đã lập PO ' + need + ', hủy yêu cầu'; }
    return need > 0 ? `Soạn một phần, lập PO cho ${need} còn thiếu` : 'Đã soạn đủ hàng theo FEFO';
  },
  async ship(db, d) {
    const r = await db.query(`UPDATE transfer SET status='SHIPPED' WHERE transfer_id=$1 AND status='PICKING'`, [d.id]);
    if (!r.rowCount) fail('Phiếu đã được xuất');
    return 'Đã xuất kho';
  },
  async receive(db, d) {
    let left = num(d.qty);
    const { rows } = await db.query(`SELECT x.transfer_line_id AS id, x.qty_shipped AS q FROM transfer_line x JOIN transfer t USING(transfer_id)
      WHERE t.transfer_id=$1 AND t.status='SHIPPED' ORDER BY 1 FOR UPDATE`, [d.id]);
    if (!rows.length) fail('Phiếu đã được nhận');
    if (left > rows.reduce((a, x) => a + x.q, 0)) fail('Số thực nhận lớn hơn số đã xuất');
    for (const x of rows) { const q = Math.min(left, x.q); left -= q; await db.query(`UPDATE transfer_line SET qty_received=$2 WHERE transfer_line_id=$1`, [x.id, q]); }
    await db.query(`UPDATE transfer SET status='RECEIVED' WHERE transfer_id=$1`, [d.id]);
    return 'Đã nhận hàng, đóng yêu cầu';
  },
  async reset(db, d) {
    if (!process.env.RESET_KEY || d.key !== process.env.RESET_KEY) fail('Sai mã reset');
    for (const f of ['schema.sql', 'seed.sql', 'triggers.sql']) await db.query(sql(f).replace(/^\s*(BEGIN|COMMIT);/gm, ''));
    return 'Đã nạp lại dữ liệu mẫu';
  }
};

module.exports = async (req, res) => {
  let db, broken;
  try {
    db = await pool.connect();
    await db.query(`BEGIN; SET LOCAL timezone='Asia/Ho_Chi_Minh'`);
    let out = {};
    if (req.method === 'POST') {
      const d = req.body || {};
      if (!Object.hasOwn(ACTIONS, d.action)) fail('Thao tác không hợp lệ');
      // xếp hàng các thao tác ghi để không soạn trùng tồn kho
      await db.query('SELECT pg_advisory_xact_lock(1)');
      out.message = await ACTIONS[d.action](db, d);
    } else for (const [k, q] of Object.entries(QUERIES)) out[k] = (await db.query(q)).rows;
    await db.query('COMMIT');
    res.status(200).json(out);
  } catch (e) {
    if (db) await db.query('ROLLBACK').catch(() => { broken = true; });
    console.error(e);
    const error = e.code === 'P0001' ? e.message : e.code === '42P01' ? 'Database chưa có bảng. Bấm "Nạp lại dữ liệu".' : 'Lỗi máy chủ, xem Logs trên Vercel';
    res.status(400).json({ error, code: e.code });
  } finally { db?.release(broken); }
};
