Sweet—here’s a drop-in **README.md** you can paste into your repo. I tailored it to the stack you’ve set up (Postgres + pgAdmin + Kafka + Kafka UI on a shared external network), with optional services behind profiles. Your repo already has `compose.yml`, `.env`, and a `Makefile`, so the sections below reference those directly. ([GitHub][1])

---

# LocalLabSetup

Spin up a **local infra box** with Docker Compose—Postgres, Kafka, and helpful UIs—on a shared custom network so any app can plug in and start developing fast.

> **What you get (core)**
>
> * **Postgres 16** (DB)
> * **pgAdmin** (DB UI)
> * **Kafka (KRaft)** (broker, no Zookeeper)
> * **Kafka UI** (topics/consumers browser)
> * One reusable Docker network: **`nemonet`**

> **Optional add-ons (via profiles)**
> RabbitMQ (`mq`), MinIO S3 (`s3`), Elasticsearch (`search`), Mailpit SMTP (`tools`), Jaeger tracing (`observability`), Localstack (`aws`).

---

## Prerequisites

* Docker Desktop / Docker Engine + Compose v2
* (Recommended) Enable virtualization / allocate ≥ 4GB RAM if using Elasticsearch
* A custom Docker network (once):

  ```bash
  docker network create nemonet
  ```

---

## Project layout

```
LocalLabSetup/
├─ compose.yml
├─ .env              # fill this; not committed
├─ Makefile          # helper targets (optional use)
└─ README.md
```

---

## 1) Configure environment

Create `.env` next to `compose.yml`:

```env
# Postgres
POSTGRES_DB=appdb
POSTGRES_USER=postgres
POSTGRES_PASSWORD=supersecret
POSTGRES_PORT=5432
PGADMIN_EMAIL=admin@example.com
PGADMIN_PASSWORD=admin
PGADMIN_PORT=5050

# Kafka
KAFKA_PORT=9092
KAFKA_UI_PORT=8080
```

> **Note:** Kafka is configured with **two listeners** in `compose.yml`:
>
> * Internal (containers): `kafka:9092`
> * External (your laptop): `localhost:19092`
>   If you change ports, update your clients accordingly.

---

## 2) Start the core stack

Using Docker Compose:

```bash
docker compose up -d
docker compose ps
```

Using the Makefile (if you prefer):

```bash
make up
make ps
```

> If you see “no service selected”, you likely invoked profiles without specifying any. See **Profiles** section below.

---

## 3) URLs & connection strings

**UIs**

* pgAdmin → [http://localhost:\${PGADMIN\_PORT}](http://localhost:${PGADMIN_PORT}) (default **5050**)
* Kafka UI → [http://localhost:\${KAFKA\_UI\_PORT}](http://localhost:${KAFKA_UI_PORT}) (default **8080**)

**Postgres**

* From laptop: `host=localhost port=5432 user=postgres password=supersecret dbname=appdb`
* From containers on `nemonet`: `host=postgres port=5432 ...`

**Kafka**

* From laptop (external listener): `bootstrap.servers=localhost:19092`
* From containers on `nemonet`: `bootstrap.servers=kafka:9092`

---

## 4) Profiles (optional services)

Start any combination by passing `--profile`:

```bash
# Examples:
docker compose --profile mq up -d             # RabbitMQ + mgmt UI
docker compose --profile s3 up -d             # MinIO + console
docker compose --profile aws up -d            # Localstack
docker compose --profile search up -d         # Elasticsearch
docker compose --profile tools up -d          # Mailpit
docker compose --profile observability up -d  # Jaeger
```

Want them on by default? Put this in `.env`:

```
COMPOSE_PROFILES=mq,s3,search,tools,observability,aws
```

---

## 5) Sanity checks

**Postgres**

```bash
# psql from host
psql "host=localhost port=${POSTGRES_PORT} user=${POSTGRES_USER} password=${POSTGRES_PASSWORD} dbname=${POSTGRES_DB}" -c "select now();"
```

**Kafka (inside container)**

```bash
# Create topic
docker compose exec kafka bash -lc "/opt/bitnami/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic test"

# Produce one message
docker compose exec -T kafka bash -lc "echo 'hi-nemo' | /opt/bitnami/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic test"

# Consume from beginning
docker compose exec kafka bash -lc "/opt/bitnami/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic test --from-beginning --timeout-ms 3000"
```

Then open **Kafka UI** and verify the `test` topic/messages.

---

## 6) How apps connect

You can run your services **in Docker** (attach to `nemonet`) or **on your laptop** (use localhost ports).

* **Dockerized app**:

  ```bash
  docker network connect nemonet <your_app_container>
  ```

  Use hosts: `postgres:5432`, `kafka:9092`

* **Host app**:
  Use `localhost:${POSTGRES_PORT}` for Postgres and `localhost:19092` for Kafka.

---

## 7) Common commands

```bash
# Bring up/down everything
docker compose up -d
docker compose down

# See logs
docker compose logs -f postgres
docker compose logs -f kafka

# Validate final rendered config
docker compose config

# Remove volumes (DB data gone!)
docker compose down -v
```

Makefile equivalents (if present):

```bash
make up              # up (optionally: PROFILES="db,kafka,tools")
make down            # down
make reset           # down -v (danger: data loss)
make ps              # list containers
make logs SERVICE=kafka
make config
```

---

## 8) Troubleshooting

**“no service selected”**
– You ran `docker compose up` with only profiled services selected. Either start with `--profile …` or remove `profiles:` from services you always want up.
Check what Compose sees:

```bash
docker compose config --services
docker compose config --profiles
```

**Kafka clients on host can’t connect**
– Ensure you’re using `localhost:19092` (external listener) in your client. If you changed ports, update `KAFKA_CFG_ADVERTISED_LISTENERS` in `compose.yml`.

**External network not found**
– You set `nemonet` as external. Create it once:

```bash
docker network create nemonet
```

**Port already in use**
– Change the port in `.env` (e.g., `POSTGRES_PORT=5433`) and re-`up`.

---

## 9) Notes & scope

* This setup is for **local development only**. Do not use in production.
* Data stays in Docker **named volumes** (e.g., `pgdata`, `kafkadata`) across restarts.
* You can add more infra services following the same pattern (join `nemonet`, expose a port only if you need host access).

---

## 10) License

MIT (or your preferred license)

---

If you want, I can also add a **seed SQL** and a tiny **sweeper job** service for clearing expired seat holds (for your Seat Inventory/Reservation flow) so the repo becomes a full local lab for that project.

[1]: https://github.com/nemogpt/LocalLabSetup "GitHub - nemogpt/LocalLabSetup: This repo contains all Local setup via Docker to run database and kafka and redis and many other techs"
