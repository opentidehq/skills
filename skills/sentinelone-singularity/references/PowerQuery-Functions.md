# PowerQuery function reference

Read with `../SKILL.md` section 4.

| Function | Purpose | Example |
|---|---|---|
| `count()` | Event count | `group count() by user.name` |
| `countDistinct(field)` | Distinct count | `countDistinct(endpoint.name) as host_count` |
| `min(field)` / `max(field)` | Range bounds | `min(timestamp) as first` |
| `sum(field)` / `avg(field)` | Arithmetic | `sum(bytes) as total_bytes` |
| `split(field, delim)` | String split | `split(user, "\\\\")[0]` |
| `geo_ip_country(ip)` | IP to country | `geo_ip_country(src.ip.address)` |
| `geo_ip_location(ip)` | IP to lat/lon | `geo_ip_location(src.ip.address)` |
| `geo_distance(loc1, loc2)` | Distance in km | `geo_distance(geo_ip_location(a.ip), geo_ip_location(b.ip))` |
| `running_sum(n)` | Running total | `running_sum(1)` for row numbering |
| `abs(n)` | Absolute value | `abs(b.timestamp - a.timestamp)` |
| `parse "pattern"` | Field extraction | `parse "User: $user$"` |
| `columns` | Field projection | `columns timestamp, user.name, src.ip.address` |
| `sort` | Ordering | `sort -count` (descending) |
| `transaction` | Group sequential events | Transaction-based correlation |
| `join` | Cross-stream join | `join a=(...), b=(...) on key` |
