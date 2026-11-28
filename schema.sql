CREATE TABLE IF NOT EXISTS users(
  id INTEGER PRIMARY KEY, username TEXT UNIQUE NOT NULL,
  pw_hash TEXT NOT NULL, created TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS builds(
  id TEXT PRIMARY KEY, name TEXT, tag TEXT, env TEXT, modules TEXT,
  api_key TEXT UNIQUE, prefire_id TEXT, created TEXT, downloads INTEGER DEFAULT 0,
  exe_status TEXT DEFAULT 'none', exe_error TEXT, exe_ts TEXT, exe_size INTEGER);
CREATE TABLE IF NOT EXISTS victims(
  id TEXT PRIMARY KEY, build_id TEXT, host TEXT, user TEXT, ip TEXT, cc TEXT,
  city TEXT, lat REAL, lon REAL, os TEXT, elevated INTEGER DEFAULT 0, env TEXT,
  mc_info TEXT, first_seen TEXT, last_seen TEXT, sysinfo TEXT,
  UNIQUE(build_id, host));
CREATE TABLE IF NOT EXISTS logs(
  id INTEGER PRIMARY KEY AUTOINCREMENT, victim_id TEXT, type TEXT,
  ok INTEGER, msg TEXT, ts TEXT);
CREATE TABLE IF NOT EXISTS files(
  id INTEGER PRIMARY KEY AUTOINCREMENT, victim_id TEXT, category TEXT,
  name TEXT, size INTEGER, data BLOB, ts TEXT);
CREATE TABLE IF NOT EXISTS commands(
  id INTEGER PRIMARY KEY AUTOINCREMENT, victim_id TEXT, cmd TEXT, args TEXT,
  status TEXT DEFAULT 'pending', output TEXT, created TEXT, done TEXT);
CREATE TABLE IF NOT EXISTS keystrokes(
  id INTEGER PRIMARY KEY AUTOINCREMENT, victim_id TEXT, window TEXT,
  data TEXT, ts TEXT);
CREATE INDEX IF NOT EXISTS idx_cmd ON commands(victim_id, status);
CREATE INDEX IF NOT EXISTS idx_logs ON logs(victim_id, id);
CREATE INDEX IF NOT EXISTS idx_keys ON keystrokes(victim_id, id);
