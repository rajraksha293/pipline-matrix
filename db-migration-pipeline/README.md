# DB Migration Pipeline

Local DevOps project: **PostgreSQL + Flyway + Jenkins + pgAdmin + Prometheus + Grafana + Health API**

Runs entirely in Docker — ~1–1.5 GB RAM, zero cloud dependency.

---

## Stack

| Service           | Port  | Purpose                                |
|-------------------|-------|----------------------------------------|
| PostgreSQL 16     | 5432  | Primary database                       |
| Flyway 10         | —     | Migration runner (exits after migrate) |
| Jenkins LTS       | 8080  | CI pipeline (at `/jenkins`)            |
| pgAdmin 4         | 5050  | DB GUI                                 |
| postgres_exporter | 9187  | Metrics for Prometheus                 |
| Prometheus        | 9090  | Metrics collection                     |
| Grafana           | 3000  | Dashboards                             |
| Health API        | 8000  | Custom FastAPI health/status endpoint  |

---

## Quick Start

```bash
# 1. Clone / unzip this project
cd db-migration-pipeline

# 2. Start all services
docker compose up -d

# 3. Watch Flyway apply all 4 migrations
docker compose logs -f flyway

# 4. (Optional) Insert sample data
./scripts/seed.sh

# 5. Validate schema integrity
./scripts/validate.sh
```

---

## Migrations

| Version | File                                  | What it does                            |
|---------|---------------------------------------|-----------------------------------------|
| V1      | V1__initial_schema.sql                | users, products, orders, audit log      |
| V2      | V2__add_analytics_tables.sql          | page_views, product_views, tags         |
| V3      | V3__add_user_profile_and_roles.sql    | roles, profiles, login_attempts         |
| V4      | V4__performance_indexes_and_views.sql | composite indexes, views, functions     |

### Add a new migration
Create `db/migrations/V5__your_description.sql` and run:
```bash
docker compose run --rm flyway migrate
```

---

## Rollback

Emergency rollback to version N:
```bash
./scripts/rollback.sh <target_version>
# Example: roll back V4 and V3, land on V2:
./scripts/rollback.sh 2
```

---

## Health API

```
GET http://localhost:8000/health       # Liveness + migration count
GET http://localhost:8000/migrations   # Flyway history
GET http://localhost:8000/tables       # Table row counts
GET http://localhost:8000/metrics      # Prometheus text format
GET http://localhost:8000/docs         # Swagger UI
```

---

## Monitoring

- **Grafana**: http://localhost:3000 (admin / admin123)
  - Dashboard: *PostgreSQL — Migration Pipeline*
- **Prometheus**: http://localhost:9090
- **pgAdmin**: http://localhost:5050 (admin@local.dev / admin123)

---

## Jenkins

http://localhost:8080/jenkins (admin / admin123)

The `Jenkinsfile` defines a pipeline with stages:
1. Validate migration file names
2. Health check (Postgres readiness)
3. Migration plan (`flyway info`)
4. Run migrations (`flyway migrate`)
5. Schema validation (PL/pgSQL checks)
6. Migration report + audit log

---

## Security Notes

- **Never commit `.env` with real credentials**
- Change all default passwords before any network exposure
- The `analyst_role` DB user has read-only access to views

---

## Resource Usage (Mi Notebook 14)

| Service        | RAM estimate |
|----------------|-------------|
| postgres       | ~80 MB      |
| jenkins        | ~512 MB     |
| grafana        | ~100 MB     |
| prometheus     | ~60 MB      |
| pgadmin        | ~100 MB     |
| health-api     | ~50 MB      |
| **Total**      | **~900 MB** |
