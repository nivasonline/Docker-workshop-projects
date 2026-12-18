# Docker-Based MySQL 8.4 + phpMyAdmin Project

A complete, beginner-friendly local database management environment built with **Docker** and **Docker Compose**. It runs **MySQL 8.4** and **phpMyAdmin** in two isolated containers connected over a private Docker bridge network, with automatic database initialization and persistent storage.

You can manage your MySQL databases, tables, and SQL queries directly from your browser at `http://localhost:8080` without installing MySQL or PHP directly on your Windows 11 machine.

---

## Table of Contents

1. [Project Architecture](#1-project-architecture)
2. [Technologies Used](#2-technologies-used)
3. [Docker Core Concepts (Beginner Guide)](#3-docker-core-concepts-beginner-guide)
4. [Project Structure](#4-project-structure)
5. [Configuration Explained (What & Why)](#5-configuration-explained-what--why)
6. [Prerequisites & Setup on Windows 11 (PowerShell)](#6-prerequisites--setup-on-windows-11-powershell)
7. [Running the Project & Accessing phpMyAdmin](#7-running-the-project--accessing-phpmyadmin)
8. [Login Credentials & Environment Variables](#8-login-credentials--environment-variables)
9. [Hands-On Database Walkthrough (CRUD & SQL)](#9-hands-on-database-walkthrough-crud--sql)
10. [How Docker Networking Works](#10-how-docker-networking-works)
11. [How Docker Volumes Preserve Data](#11-how-docker-volumes-preserve-data)
12. [Essential Docker Commands Reference](#12-essential-docker-commands-reference)
13. [Troubleshooting Common Errors](#13-troubleshooting-common-errors)

---

## 1. Project Architecture

This project runs two independent containers orchestrated by Docker Compose:

- **Container 1 (`mysql-db`)**: Runs `mysql:8.4`, initializes the `college` database and `students` table from `sql/init.sql` on first startup, stores data in the `mysql-data` volume, and listens internally on port `3306` without exposing MySQL directly to your Windows host.
- **Container 2 (`phpmyadmin`)**: Runs `phpmyadmin:latest`, exposes web port `80` to host port `8080`, waits until `mysql-db` passes its health check, and connects to MySQL internally using the Compose service name `mysql`.

```mermaid
flowchart LR
    Browser["Web Browser on Windows 11 (http://localhost:8080)"]
    HostPort["Host Port Mapping (8080 to Container 80)"]

    subgraph DockerHost["Docker Desktop Engine"]
        subgraph Network["Custom Bridge Network: db-network"]
            PMA["Container: phpmyadmin (Image: phpmyadmin:latest, Port 80)"]
            MySQL["Container: mysql-db, Service: mysql (Image: mysql:8.4, Internal Port 3306)"]
        end

        Volume["Named Volume: mysql-data (/var/lib/mysql)"]
        InitSQL["Host Bind Mount: ./sql/init.sql (/docker-entrypoint-initdb.d/init.sql)"]
    end

    Browser -->|"HTTP Request"| HostPort
    HostPort --> PMA
    PMA -->|"TCP via DNS: mysql:3306"| MySQL
    MySQL <-->|"Read and Write Data"| Volume
    InitSQL -.->|"First Boot Only"| MySQL
```

---

## 2. Technologies Used

| Technology | Role in This Project |
| :--- | :--- |
| **Docker** | Runs MySQL and phpMyAdmin in isolated, reproducible containers |
| **Docker Compose** | Defines and coordinates both containers, networks, volumes, and health checks in one file |
| **MySQL 8.4** | Relational database server storing the `college` database and `students` table |
| **phpMyAdmin** | Web-based graphical UI for browsing tables, running SQL, and managing databases |
| **Docker Bridge Network** | Private virtual network (`db-network`) enabling DNS resolution by service name |
| **Docker Named Volume** | Persistent storage (`mysql-data`) so database records survive container restarts and removals |

---

## 3. Docker Core Concepts (Beginner Guide)

Before running commands, it helps to know how the four core Docker building blocks fit together:

| Concept | What It Is | Real-World Analogy | In This Project |
| :--- | :--- | :--- | :--- |
| **Image** | A read-only blueprint containing an app and its dependencies | A recipe or class definition | `mysql:8.4` and `phpmyadmin:latest` |
| **Container** | A live, running instance created from an image | A dish cooked from a recipe (or an object instance) | `mysql-db` and `phpmyadmin` |
| **Volume** | Persistent storage managed by Docker outside a container's temporary filesystem | An external hard drive plugged into a computer | `mysql-data` (stores `/var/lib/mysql`) |
| **Network** | A virtual private network allowing selected containers to talk securely | An isolated office Wi-Fi / LAN | `db-network` (custom bridge network) |

**Why this matters:** Containers are designed to be disposable—you can stop, delete, and recreate a container at any time. Because your database files live inside the **volume** (`mysql-data`) rather than inside the container's writable layer, your data stays safe!

---

## 4. Project Structure

```text
mysql-docker-project/
│
├── docker-compose.yml   # Defines services, network, volume, health checks, and port mappings
├── .env                 # Active environment variables (secrets — ignored by Git)
├── .env.example         # Safe template showing required variables without real passwords
├── .gitignore           # Prevents .env and local artifacts from being committed to Git
├── README.md            # Complete setup, architecture, and troubleshooting guide
│
└── sql/
    └── init.sql         # Runs automatically on first boot to create the students table and sample data
```

---

## 5. Configuration Explained (What & Why)

Every setting in `docker-compose.yml`, `.env`, and `sql/init.sql` exists for a specific reason:

### `docker-compose.yml` Settings

| Configuration | What It Does | Why It Is Required |
| :--- | :--- | :--- |
| `image: mysql:8.4` | Pulls the official MySQL 8.4 image | Pins a modern LTS MySQL release instead of drifting across major versions |
| `container_name: mysql-db` | Gives the container a predictable name | Lets you run `docker exec -it mysql-db ...` without looking up generated container names |
| `restart: unless-stopped` | Restarts containers automatically after crashes or Docker Desktop restarts | Keeps your environment ready unless you explicitly stop or remove it |
| `expose: ["3306"]` (no `ports:` on MySQL) | Documents port `3306` internally without publishing it to Windows | Keeps the database secure from direct host/LAN exposure; only containers on `db-network` can reach it |
| `ports: ["${PHPMYADMIN_PORT:-8080}:80"]` | Maps host port `8080` to container port `80` | Allows your Windows browser to reach phpMyAdmin at `http://localhost:8080` |
| `PMA_HOST: mysql` | Tells phpMyAdmin the MySQL server hostname | Docker's internal DNS resolves the service name `mysql` to the `mysql-db` container's IP |
| `healthcheck` on `mysql` | Runs `mysqladmin ping -h 127.0.0.1` every 10 seconds | Confirms MySQL has finished `init.sql` and is accepting TCP connections |
| `depends_on: mysql: condition: service_healthy` | Delays `phpmyadmin` startup until `mysql` is healthy | Prevents phpMyAdmin connection errors during MySQL's initial setup window |
| `networks: db-network` (`driver: bridge`) | Creates an isolated user-defined bridge network | Enables automatic container DNS resolution by service name (`mysql`) |
| `volumes: mysql-data:/var/lib/mysql` | Mounts a persistent named volume into MySQL's data directory | Preserves databases, tables, and rows across restarts and `docker compose down` |
| `./sql/init.sql:/docker-entrypoint-initdb.d/init.sql:ro` | Mounts `init.sql` read-only into MySQL's initialization directory | Automatically creates the `students` table and sample rows when `mysql-data` is first created |

### Environment Variables (`.env` vs `.env.example`)

- **`.env`**: Read automatically by Docker Compose (`${VAR}` substitutions). It keeps passwords out of `docker-compose.yml` so credentials are never hardcoded in version control.
- **`.env.example`**: Committed to Git with safe placeholder values so anyone cloning the repo knows which variables to configure.
- **`.gitignore`**: Lists `.env` so Git never tracks or pushes your local passwords.

---

## 6. Prerequisites & Setup on Windows 11 (PowerShell)

### Prerequisites

1. **Windows 11** with **WSL 2** enabled (Docker Desktop prompts to enable this automatically during install).
2. **Docker Desktop for Windows**:
   - Download from [Docker Desktop](https://www.docker.com/products/docker-desktop/).
   - Install and launch Docker Desktop. Wait until the whale icon in the system tray shows **Engine running**.
3. **PowerShell** (Windows PowerShell 5.1 or PowerShell 7+).

Verify Docker and Docker Compose are working in PowerShell:

```powershell
docker --version
docker compose version
```

> **Note:** If `docker compose version` says `unknown command`, check whether your installation provides the standalone binary `docker-compose version` or ensure Docker Desktop is updated and running.

### Setup Steps

1. Open **PowerShell** and navigate into the project directory:

   ```powershell
   cd "c:\dock\sql using docker\mysql-docker-project"
   ```

2. Check that `.env` exists (if you cloned from Git where `.env` is ignored, copy `.env.example`):

   ```powershell
   if (-not (Test-Path .env)) { Copy-Item .env.example .env }
   ```

3. (Optional) Open `.env` in Notepad or VS Code to customize passwords or the phpMyAdmin port:

   ```powershell
   notepad .env
   ```

4. Validate the Compose configuration before starting:

   ```powershell
   docker compose config
   ```

   If `.env` is valid, this outputs the resolved YAML configuration with no errors.

---

## 7. Running the Project & Accessing phpMyAdmin

### Start Both Containers

Run the following command in PowerShell inside `mysql-docker-project`:

```powershell
docker compose up -d
```

First-time startup pulls `mysql:8.4` and `phpmyadmin:latest`, creates the `db-network` bridge network, creates the `mysql-data` volume, initializes `sql/init.sql`, and starts phpMyAdmin once MySQL becomes healthy.

Check container status:

```powershell
docker compose ps
```

Wait until `mysql-db` shows `(healthy)` and `phpmyadmin` shows `Up` (usually 15–30 seconds on first run).

### Open phpMyAdmin in Your Browser

Open your browser and go to:

```text
http://localhost:8080
```

*(If you changed `PHPMYADMIN_PORT` in `.env`, replace `8080` with your chosen port.)*

---

## 8. Login Credentials & Environment Variables

Default credentials configured in `.env`:

| Variable | Default Value | Purpose |
| :--- | :--- | :--- |
| `MYSQL_ROOT_PASSWORD` | `CollegeRoot_2026` | Password for the `root` superuser |
| `MYSQL_DATABASE` | `college` | Initial database created on first startup |
| `MYSQL_USER` | `college_user` | Normal (non-root) user with full permissions on `college` |
| `MYSQL_PASSWORD` | `CollegeUser_2026` | Password for `college_user` |
| `PHPMYADMIN_PORT` | `8080` | Local browser port mapped to phpMyAdmin |

### Which Account Should You Log In With?

- **Normal user (`college_user` / `CollegeUser_2026`)**: Best for everyday work inside the `college` database (browsing `students`, inserting/updating/deleting rows, creating tables inside `college`).
- **Administrator (`root` / `CollegeRoot_2026`)**: Required when creating **brand-new databases** or managing users and global privileges.

---

## 9. Hands-On Database Walkthrough (CRUD & SQL)

Use these steps to verify all core features after logging into phpMyAdmin at `http://localhost:8080`.

### 1. View the Preloaded `students` Table

1. Log in as `root` (password: `CollegeRoot_2026`) or `college_user` (password: `CollegeUser_2026`).
2. In the left sidebar, click **`college`** -> **`students`**.
3. Click the **Browse** tab to see the 6 sample student records loaded by `sql/init.sql`.

### 2. Create a New Database (Requires `root`)

1. Click **New** at the top of the left sidebar (or open the **SQL** tab).
2. Enter database name `library` (collation `utf8mb4_unicode_ci`) and click **Create**—or run:

   ```sql
   CREATE DATABASE IF NOT EXISTS library;
   ```

### 3. Create a New Table

1. Select the `college` database in the left sidebar.
2. Open the **SQL** tab and run:

   ```sql
   CREATE TABLE IF NOT EXISTS courses (
       course_id INT AUTO_INCREMENT PRIMARY KEY,
       course_code VARCHAR(20) NOT NULL UNIQUE,
       title VARCHAR(120) NOT NULL,
       credits INT NOT NULL
   );
   ```

### 4. Insert Records

Open the **SQL** tab inside `college` (or use the **Insert** tab on `students`) and run:

```sql
INSERT INTO students (name, email, branch, age)
VALUES ('Meera Iyer', 'meera.iyer@college.edu', 'Data Science', 20);
```

### 5. Update Records

```sql
UPDATE students
SET branch = 'Computer Science', age = 21
WHERE email = 'meera.iyer@college.edu';
```

### 6. Delete Records

```sql
DELETE FROM students
WHERE email = 'meera.iyer@college.edu';
```

### 7. Execute Custom SQL Queries

In phpMyAdmin's **SQL** tab (or via `docker exec`), run queries such as:

```sql
SELECT id, name, branch, age
FROM students
WHERE age >= 20
ORDER BY name ASC;
```

You can also run SQL directly from PowerShell inside the MySQL container:

```powershell
docker exec -it mysql-db mysql -u root -p
```

Once at the `mysql>` prompt, enter your `MYSQL_ROOT_PASSWORD`, then run:

```sql
USE college;
SELECT * FROM students;
EXIT;
```

### 8. Verify Data Persists Across Container Restarts

1. Insert a test student row in phpMyAdmin:

   ```sql
   INSERT INTO students (name, email, branch, age)
   VALUES ('Persistence Test', 'persist@college.edu', 'Computer Science', 22);
   ```

2. Remove and recreate both containers in PowerShell (without `-v`):

   ```powershell
   docker compose down
   docker compose up -d
   ```

3. Refresh `http://localhost:8080`, log back in, and check `college.students`. The **`Persistence Test`** row is still there because `mysql-data` survived container recreation!

---

## 10. How Docker Networking Works

Inside Docker, each container has its own isolated network namespace. That means `localhost` inside the `phpmyadmin` container refers **to the `phpmyadmin` container itself**, NOT to your Windows host and NOT to `mysql-db`.

Here is how `db-network` solves this cleanly:

1. Docker Compose creates a user-defined bridge network named **`db-network`**.
2. Both `mysql` (`mysql-db`) and `phpmyadmin` attach to `db-network`.
3. Docker provides an **embedded DNS server** for user-defined bridge networks. Any container on `db-network` can look up another container using its Compose **service name** (`mysql`).
4. Because `PMA_HOST: mysql` is set on `phpmyadmin`, phpMyAdmin resolves `mysql` -> `mysql-db`'s internal IP and connects directly to port `3306` inside Docker's virtual network.
5. Your Windows host never needs port `3306` published—reducing attack surface and avoiding conflicts with any local MySQL installation on Windows.

---

## 11. How Docker Volumes Preserve Data

MySQL writes all database files, schemas, and table rows inside `/var/lib/mysql` inside the container.

- **Without a volume:** Running `docker compose down` deletes the container along with `/var/lib/mysql`, erasing your entire database.
- **With `mysql-data`:** Docker stores `/var/lib/mysql` in a managed named volume on the Docker host (`mysql-data`). Stopping, restarting, or replacing containers keeps `mysql-data` intact.

### Important Note About `sql/init.sql`

The official `mysql:8.4` entrypoint executes files inside `/docker-entrypoint-initdb.d/` **only when `/var/lib/mysql` is completely empty** (the very first time `mysql-data` is created). On all subsequent starts, MySQL skips `/docker-entrypoint-initdb.d/` so your existing tables and edits are never overwritten.

---

## 12. Essential Docker Commands Reference

Run all `docker compose` commands from inside the `mysql-docker-project` folder:

| Command | What It Does |
| :--- | :--- |
| `docker compose up -d` | Creates/starts all services, networks, and volumes in detached (background) mode |
| `docker compose down` | Stops and removes containers and the `db-network` bridge, while **preserving** the `mysql-data` volume |
| `docker compose stop` | Pauses/stops running containers without removing them |
| `docker compose start` | Starts existing stopped containers without recreating them |
| `docker compose restart` | Restarts running containers (useful after minor config changes that do not alter Compose YAML) |
| `docker compose ps` | Lists project containers, their current state, health status, and port mappings |
| `docker compose logs -f` | Streams live log output from both `mysql-db` and `phpmyadmin` (press `Ctrl+C` to exit) |
| `docker images` | Lists all Docker images downloaded locally on your machine |
| `docker volume ls` | Lists Docker volumes so you can verify `mysql-data` exists |
| `docker network ls` | Lists Docker networks so you can verify `db-network` exists |
| `docker exec -it mysql-db mysql -u root -p` | Opens an interactive MySQL CLI shell directly inside the running `mysql-db` container |

> **Warning on Data Deletion:** Never run `docker compose down -v` unless you intentionally want to wipe the `mysql-data` volume and start fresh from `sql/init.sql`!

---

## 13. Troubleshooting Common Errors

### 1. Docker Engine Not Running

- **Symptom:** `error during connect: ... open //./pipe/dockerDesktopLinuxEngine: The system cannot find the file specified` or `permission denied`.
- **Cause:** Docker Desktop is closed, still starting up, or WSL 2 failed to initialize.
- **Fix (PowerShell / Windows 11):**
  1. Launch **Docker Desktop** from the Start Menu and wait until the bottom-left status bar turns green (**Engine running**).
  2. Check WSL status if Docker Desktop fails to start:
     ```powershell
     wsl --status
     ```
  3. Retry `docker info`.

### 2. Port 8080 Already in Use

- **Symptom:** `Bind for 0.0.0.0:8080 failed: port is already allocated`.
- **Cause:** Another app (IIS, Apache, Jenkins, another container) is already listening on port `8080`.
- **Fix:**
  1. Find which process is using port `8080`:
     ```powershell
     Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue | Select-Object LocalPort, State, OwningProcess
     ```
  2. Either stop that process/container, or change `PHPMYADMIN_PORT` in `.env` (for example, `PHPMYADMIN_PORT=8081`), then run:
     ```powershell
     docker compose up -d
     ```
  3. Access phpMyAdmin at `http://localhost:8081`.

### 3. MySQL Container Failing to Start

- **Symptom:** `mysql-db` keeps restarting or exits immediately (`Exited (1)` in `docker compose ps`).
- **Cause:** Missing/invalid `.env` variables, syntax error in `sql/init.sql`, or corrupted volume permissions.
- **Fix:**
  1. Inspect MySQL logs:
     ```powershell
     docker compose logs mysql
     ```
  2. Ensure `.env` exists and `MYSQL_ROOT_PASSWORD`, `MYSQL_USER`, and `MYSQL_PASSWORD` are non-empty.
  3. Check `sql/init.sql` for SQL typos. Remember that if initialization failed midway, you may need to reset the empty/broken volume (`docker compose down -v` and `docker compose up -d`).

### 4. phpMyAdmin Unable to Connect to MySQL

- **Symptom:** Browser displays `mysqli::real_connect(): (HY000/2002): Connection refused` or `php_network_getaddresses: getaddrinfo for mysql failed`.
- **Cause:** MySQL is still initializing, `PMA_HOST` does not match the MySQL service name, or the containers are on different networks.
- **Fix:**
  1. Verify both containers are running and `mysql-db` is `(healthy)`:
     ```powershell
     docker compose ps
     ```
  2. Confirm `PMA_HOST: mysql` matches the `mysql:` service key in `docker-compose.yml`.
  3. Confirm both services list `db-network` under `networks:`:
     ```powershell
     docker network inspect db-network
     ```

### 5. Incorrect Login Credentials

- **Symptom:** phpMyAdmin displays `Access denied for user 'root'@'...' (using password: YES)` or same for `college_user`.
- **Cause:** Password mismatch, or you edited `.env` **after** `mysql-data` was already created.
- **Fix:**
  1. Verify the exact username and password in `.env`.
  2. **Important:** Changing `MYSQL_ROOT_PASSWORD` or `MYSQL_PASSWORD` in `.env` does **not** update passwords inside an already-initialized `mysql-data` volume.
  3. Either log in with the original password and run `ALTER USER` inside MySQL, or recreate the volume cleanly (destroys existing data):
     ```powershell
     docker compose down -v
     docker compose up -d
     ```

### 6. Database Volume Initialization Issues (`sql/init.sql` Did Not Run)

- **Symptom:** `college` database exists, or doesn't have the `students` table, even though you edited `sql/init.sql`.
- **Cause:** `mysql-data` already existed from an earlier run, so MySQL skipped `/docker-entrypoint-initdb.d/init.sql`. Or on Windows, Docker Desktop cannot read the file share path.
- **Fix:**
  1. To re-run `sql/init.sql` cleanly from scratch (WARNING: erases existing database data):
     ```powershell
     docker compose down -v
     docker compose up -d
     ```
  2. Alternatively, keep existing data and apply SQL changes directly via phpMyAdmin's **Import** / **SQL** tab or via PowerShell:
     ```powershell
     Get-Content .\sql\init.sql -Raw | docker exec -i mysql-db mysql -u root -p
     ```
  3. Verify `sql/init.sql` was mounted as a file (not an empty directory) by checking `docker compose logs mysql`.
