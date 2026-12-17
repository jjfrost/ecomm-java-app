# Northwind Commerce

Northwind Commerce is a production-style Spring Boot reference application for demonstrating Oracle-to-PostgreSQL application and database conversion workflows. The application remains intentionally configured as an Oracle client and models an e-commerce platform with operational, financial, fulfillment, procurement, workforce, and reporting concerns.

To test the Oracle-to-PostgreSQL App Code Migration skill with this app, see [Testing with the Oracle-to-PostgreSQL App Code Migration Skill](#testing-with-the-oracle-to-postgresql-app-code-migration-skill).

## Technology

- Java 17
- Spring Boot 3.2
- Spring MVC and Bean Validation
- Spring Data JPA with Oracle sequences and native SQL
- Oracle JDBC and PL/SQL package calls
- Public demonstration UI and REST APIs
- Spring Boot Actuator and OpenAPI
- JUnit 5, Mockito, AssertJ, and JaCoCo

## Functional Areas

- Customer profiles, addresses, preferences, and loyalty
- Categories, products, attributes, images, and bundles
- Price lists, promotions, rules, and coupons
- Warehouses, inventory, reservations, and stock movements
- Shopping carts and order lifecycle management
- Payments, payment attempts, refunds, and fraud review
- Shipments, tracking events, returns, and dispositions
- Suppliers, purchase orders, and goods receipts
- Employees, reporting hierarchies, jobs, departments, and locations
- Operational auditing and management reporting

## Oracle Assumptions

The application expects objects in the `ecomm` Oracle schema. It uses:

- Schema-qualified JPA table mappings
- Schema-qualified Oracle sequences
- PL/SQL package procedures and functions through JDBC callable statements
- Oracle-specific native SQL including `NVL`, `CONNECT BY`, and `ORDER SIBLINGS BY`
- Database-managed auditing and workflow behavior

Hibernate schema generation is disabled. Database objects must exist before the application starts.

Database-specific behavior is intentionally localized. JPA mappings, Spring Data repositories, and Oracle gateway adapters own schema names, sequences, native SQL, and PL/SQL calls. Controllers, request/response models, mappers, and business-rule orchestration do not issue SQL or JDBC calls directly.

### Code-conversion surface

The reference baseline deliberately contains 26 Java files that require application-code conversion:

- 16 repositories with embedded Oracle native SQL
- 9 Oracle package gateway adapters
- 1 shared Oracle callable-statement executor

The embedded queries exercise `NVL`, `DECODE`, `INSTR`, `LISTAGG`, `JSON_VALUE`, `TRUNC`, `SYSDATE`, `SYSTIMESTAMP`, `NUMTODSINTERVAL`, `ROWNUM`, `FETCH FIRST`, `FOR UPDATE SKIP LOCKED`, and `FOR UPDATE NOWAIT`. All values remain parameter-bound; no SQL concatenation is used.

## Oracle Database Setup

The `.database/ddl-oracle` folder includes scripts that create the `ecomm` schema and load test data. Run them with SQLcl or SQL*Plus.

1. As an administrator connected to the pluggable database the app will use (for example `ORCLPDB1`), create the `ecomm` user and grant these privileges directly, not through a role:

   ```sql
   CREATE USER ecomm IDENTIFIED BY "<password>" QUOTA UNLIMITED ON users;
   GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW,
         CREATE MATERIALIZED VIEW, CREATE PROCEDURE, CREATE TRIGGER TO ecomm;
   ```

2. From the repository root, connect as `ecomm` and run the schema script, then the test data script:

   ```sql
   @.database/ddl-oracle/install.sql
   @.database/ddl-oracle/ecomm_test_data.sql
   ```

   `install.sql` creates the tables, views, materialized view, trigger, and the 9 PL/SQL packages the app calls, and stops at the first error. The data script needs an empty schema and loads 20 fixed rows into every table.

To start over, drop the user with `DROP USER ecomm CASCADE` and repeat both steps.

## Required Environment Variables

| Variable | Description |
|---|---|
| `DB_URL_ORCL` | Oracle JDBC URL |
| `DB_USERNAME` | Oracle login user with access to the `ecomm` schema |
| `DB_PASSWORD` | Oracle login password |

Example PowerShell setup:

```powershell
$env:DB_URL_ORCL = "jdbc:oracle:thin:@//localhost:1521/ORCLPDB1"
$env:DB_USERNAME = "ecomm"
$env:DB_PASSWORD = "<password>"
```

VS Code terminals inherit environment variables when the terminal process is created. After changing a user-level variable, open a new terminal or reload the persisted values into the current terminal:

```powershell
$env:DB_URL_ORCL = [Environment]::GetEnvironmentVariable("DB_URL_ORCL", "User")
$env:DB_USERNAME = [Environment]::GetEnvironmentVariable("DB_USERNAME", "User")
$env:DB_PASSWORD = [Environment]::GetEnvironmentVariable("DB_PASSWORD", "User")
```

Oracle connection establishment is bounded to 10 seconds so an unreachable listener fails clearly instead of appearing to hang.

## Build and Test

```powershell
mvn clean verify
```

The JaCoCo HTML report is generated under `target/site/jacoco/`.
The build enforces an intentionally narrow 18–22% line-coverage band for the initial reference baseline.

## Run

```powershell
mvn spring-boot:run
```

After startup:

- Operations console: `http://localhost:8080/ui/dashboard`
- OpenAPI JSON: `http://localhost:8080/v3/api-docs`
- Swagger UI: `http://localhost:8080/swagger-ui.html`
- Health: `http://localhost:8080/actuator/health`

All REST API and server-rendered UI endpoints are public for demonstration and conversion-tooling use. No login is required.

The operations console provides a responsive light-theme dashboard plus searchable/editable views for customers, products, inventory, orders, and payments. The dashboard includes a live payment-method mix donut and chronological order-revenue line chart derived through the existing application services. UI controllers do not issue SQL or call repositories directly.

## Testing with the Oracle-to-PostgreSQL App Code Migration Skill

The [`.database`](./.database) folder contains database artifacts for testing the Oracle-to-PostgreSQL App Code Migration skill against this app.

| Artifact | Contents | Use |
|---|---|---|
| [`ddl-oracle/`](./.database/ddl-oracle) | Oracle DDL for the app's original `ECOMM` schema, including the 9 PL/SQL packages the app calls, one file per object under `ECOMM/<OBJECT_TYPE>/`; `install.sql` creates the schema | Skill input `oracle-ddl-folder` (always) |
| [`ddl-oracle/ecomm_test_data.sql`](./.database/ddl-oracle/ecomm_test_data.sql) | Oracle test data: 20 fixed rows in every `ECOMM` table | Load it after `install.sql` to run the app on Oracle; see [Oracle Database Setup](#oracle-database-setup). The skill indexes only the `ECOMM` subfolder, so it skips this script |
| [`postgres-backup/migration_test_ecomm.sql`](./.database/postgres-backup/migration_test_ecomm.sql) | `pg_dump` of the converted `ecomm` schema with deterministic test data (20 rows in each of 47 tables) | Restore it to create the PostgreSQL target |
| [`coding-notes/coding_notes.json`](./.database/coding-notes/coding_notes.json) | Schema-conversion coding notes: Oracle-to-PostgreSQL mappings and the changes the application code needs | Skill input `notes` |
| [`ddl-postgres/`](./.database/ddl-postgres) | PostgreSQL DDL for the converted `ecomm` schema, one file per object under `ECOMM/<OBJECT_TYPE>/` | Fallback when no live PostgreSQL database is available |

### 1. Check the prerequisites

- The Oracle-to-PostgreSQL App Code Migration skill, installed for VS Code Copilot (with the Microsoft PostgreSQL extension) or for Copilot CLI
- Node.js 22 or later, Docker, JDK 17, and Maven, which the skill uses to build and test the app
- A PostgreSQL 17 or later server (the Docker commands in step 2 create one)

### 2. Create the PostgreSQL target

Restore the backup into a new database. These steps call it `migration_test`; if you choose another name, use it in steps 3 and 4 as well.

With Docker:

```powershell
docker run -d --name ecomm-pg -p 5432:5432 -e POSTGRES_PASSWORD=<password> postgres:17
docker exec ecomm-pg pg_isready -U postgres   # repeat until it reports "accepting connections"
docker cp .database/postgres-backup/migration_test_ecomm.sql ecomm-pg:/tmp/ecomm.sql
docker exec ecomm-pg createdb -U postgres migration_test
docker exec ecomm-pg psql -U postgres -d migration_test -v ON_ERROR_STOP=1 -f /tmp/ecomm.sql
```

If port 5432 is already in use, map another host port, for example `-p 5433:5432`.

With an existing server:

```powershell
createdb -h <host> -U <user> migration_test
psql -h <host> -U <user> -d migration_test -v ON_ERROR_STOP=1 -f .database/postgres-backup/migration_test_ecomm.sql
```

The backup starts with a `\restrict` guard, so use `psql` 17.6 or later. On a PostgreSQL 16 server, omit `-v ON_ERROR_STOP=1`; the only error is the unsupported `transaction_timeout` setting.

To reset the target between test runs, drop the database and repeat this step.

### 3. Save a connection profile

The skill connects only through a saved profile, never a password or connection string. These steps name the profile `ecomm-test`.

- **VS Code:** in the PostgreSQL extension, add a connection to the `migration_test` database and save it as `ecomm-test`.
- **Copilot CLI:** create the profile with the PostgreSQL MCP server, then type the password at the hidden prompt:

  ```powershell
  npx -y --include=optional @microsoft/postgres-mcp@0.2.0 connection add ecomm-test "host=localhost port=5432 user=postgres dbname=migration_test sslmode=disable" --access-mode ro
  npx -y --include=optional @microsoft/postgres-mcp@0.2.0 connection set-password ecomm-test
  ```

### 4. Run the skill

Conversion edits the code in place, so create a new branch first. Then, from the repository root, run an assessment:

```text
/oracle-application-to-postgresql-migration mode=assess codebase=. postgres-connection=ecomm-test database=migration_test schema=ecomm oracle-ddl-folder=.database/ddl-oracle notes=.database/coding-notes/coding_notes.json
```

Then convert, adding the options you want to test:

```text
/oracle-application-to-postgresql-migration mode=convert codebase=. postgres-connection=ecomm-test database=migration_test schema=ecomm oracle-ddl-folder=.database/ddl-oracle notes=.database/coding-notes/coding_notes.json options=tests
```

To run both stages in one pass, use `mode=assess-and-convert`. The skill writes its reports under `.github/migrate-oracle-app/`.

- Pass `.database/ddl-oracle` as `oracle-ddl-folder`, not `.database`. The parent folder contains two `ECOMM` schema folders, so the skill rejects it as ambiguous.
- The PostgreSQL target differs from the Oracle schema, so expect findings. PostgreSQL has no packages, so the package members are schema-level routines, and the two `HR_PKG` procedures became functions. The inventory audit trigger is missing, `product_sales_mv` is a plain view, several core tables have narrower columns, and many routines validate more than the Oracle packages do. The coding notes list these and the other high-impact items.

### 5. Without a live PostgreSQL database

If you can't run PostgreSQL, the skill's offline Modernize edition can use the PostgreSQL DDL as a schema snapshot instead. Create `.github/modernize/oracle-postgres.json`:

```json
{
  "oracle-ddl-folder": ".database/ddl-oracle",
  "oracle-schema": "ECOMM",
  "postgres-ddl-folder": ".database/ddl-postgres/ECOMM"
}
```

Then run the offline assessment as described in the skill's Modernize integration guide.

Point `postgres-ddl-folder` at the `ECOMM` subfolder. The snapshot reader rejects folders that contain other files, such as the `.json` reports in `.database/ddl-postgres`, and it rejects data dumps such as the backup. A snapshot can't show what exists in a live database, so target validation stays incomplete in this mode.
