// 车手对战的服务器（Cloudflare Workers + D1 数据库）。怎么开通见 tasks/开通对战服务器.md
// 整个文件复制粘贴到 Cloudflare 的在线编辑器里就行；数据库绑定的名字必须叫 DB。表会自己建好。
//   POST /car  {uid, key, pw, code}  上传 / 更新我的车（每人只留最新一份）
//   POST /del  {uid, key}            删掉我的车
//   GET  /cars?pw=战力&uid=我        战力最接近的 10 辆车（不含自己）
//   GET  /                           看看服务器好没好

const KEEP_DAYS = 120;      // 多久没更新的车自动清掉
const IP_PER_DAY = 100;     // 一个网络地址一天最多上传几次
const GAP = 10;             // 同一个人两次上传至少隔几秒

const HEAD = {
  "Content-Type": "application/json; charset=utf-8",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "Content-Type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Cache-Control": "no-store",
};
const out = (status, data) => new Response(JSON.stringify(data), { status, headers: HEAD });

async function sha(s) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}

let ready = false;
async function tables(db) {
  if (ready) return;
  await db.batch([
    db.prepare("CREATE TABLE IF NOT EXISTS cars(uid TEXT PRIMARY KEY, key TEXT NOT NULL, pw INTEGER NOT NULL, code TEXT NOT NULL, at INTEGER NOT NULL)"),
    db.prepare("CREATE INDEX IF NOT EXISTS i_pw ON cars(pw)"),
    db.prepare("CREATE INDEX IF NOT EXISTS i_at ON cars(at)"),
    db.prepare("CREATE TABLE IF NOT EXISTS lim(id TEXT PRIMARY KEY, day INTEGER NOT NULL, n INTEGER NOT NULL)"),
  ]);
  ready = true;
}

async function cars(url, db) {
  const n = Number(url.searchParams.get("pw") || 0);
  if (!Number.isFinite(n)) return out(400, { err: "pw" });
  const pw = Math.max(0, Math.min(100000, Math.round(n)));
  const me = (url.searchParams.get("uid") || "").slice(0, 16);
  // 上下各找 10 辆再挑最近的：只走索引，人多了也快、也省额度
  const [up, dn] = await db.batch([
    db.prepare("SELECT code, pw FROM cars WHERE pw >= ?1 AND uid <> ?2 ORDER BY pw LIMIT 10").bind(pw, me),
    db.prepare("SELECT code, pw FROM cars WHERE pw < ?1 AND uid <> ?2 ORDER BY pw DESC LIMIT 10").bind(pw, me),
  ]);
  const near = [...up.results, ...dn.results].sort((a, b) => Math.abs(a.pw - pw) - Math.abs(b.pw - pw)).slice(0, 10);
  return out(200, { cars: near.map((r) => r.code) });
}

async function post(req, path, db) {
  if (Number(req.headers.get("Content-Length") || 0) > 6000) return out(413, { err: "size" });
  const text = await req.text();
  if (text.length > 6000) return out(413, { err: "size" });
  let d;
  try {
    d = JSON.parse(text);
  } catch {
    return out(400, { err: "bad" });
  }
  if (!d || typeof d.uid !== "string" || typeof d.key !== "string" || !/^[0-9a-f]{16}$/.test(d.uid) || !/^[0-9a-f]{32}$/.test(d.key)) return out(400, { err: "bad" });
  const isCar = path === "/car";
  if (isCar && (typeof d.code !== "string" || !/^RS1\.[A-Za-z0-9+/]{8,3990}={0,2}$/.test(d.code) || typeof d.pw !== "number" || !(d.pw >= 0 && d.pw <= 100000))) return out(400, { err: "bad" });
  const key = await sha(d.key); // 只存钥匙的指纹
  const now = Math.floor(Date.now() / 1000);
  const old = await db.prepare("SELECT key, at FROM cars WHERE uid = ?1").bind(d.uid).first();
  if (old && old.key !== key) return out(403, { err: "key" });
  if (!isCar) {
    if (old) await db.prepare("DELETE FROM cars WHERE uid = ?1").bind(d.uid).run();
    return out(200, { ok: true });
  }
  if (old && now - old.at < GAP) return out(429, { err: "slow" });
  // 防刷：每个网络地址一天最多传多少次（不存地址本身，只存和日期混在一起的指纹，过期就删）
  const day = Math.floor(now / 86400);
  const id = (await sha(day + "|" + (req.headers.get("CF-Connecting-IP") || "?"))).slice(0, 24);
  const c = await db.prepare("INSERT INTO lim(id, day, n) VALUES(?1, ?2, 1) ON CONFLICT(id) DO UPDATE SET n = n + 1 RETURNING n").bind(id, day).first();
  if (c.n > IP_PER_DAY) return out(429, { err: "slow" });
  await db
    .prepare("INSERT INTO cars(uid, key, pw, code, at) VALUES(?1, ?2, ?3, ?4, ?5) ON CONFLICT(uid) DO UPDATE SET pw = ?3, code = ?4, at = ?5 WHERE key = ?2")
    .bind(d.uid, key, Math.round(d.pw), d.code, now)
    .run();
  if (Math.random() < 0.02) await clean(db, now, day); // 偶尔顺手打扫
  return out(200, { ok: true });
}

async function clean(db, now, day) {
  await db.batch([
    db.prepare("DELETE FROM cars WHERE at < ?1").bind(now - KEEP_DAYS * 86400),
    db.prepare("DELETE FROM lim WHERE day < ?1").bind(day),
  ]);
}

export default {
  async fetch(req, env) {
    try {
      const url = new URL(req.url);
      if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: HEAD });
      if (!env.DB) return out(500, { err: "没有绑定数据库：绑定的名字要叫 DB" });
      await tables(env.DB);
      if (req.method === "GET" && url.pathname === "/") return out(200, { ok: true, msg: "车手对战服务器正常" });
      if (req.method === "GET" && url.pathname === "/cars") return await cars(url, env.DB);
      if (req.method === "POST" && (url.pathname === "/car" || url.pathname === "/del")) return await post(req, url.pathname, env.DB);
      return out(404, { err: "no" });
    } catch (e) {
      console.error(e);
      return out(500, { err: "server" });
    }
  },
};
