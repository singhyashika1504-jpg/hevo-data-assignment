# Hevo Data Engineering Assignment

## Overview

This project demonstrates an end-to-end data pipeline
using PostgreSQL, Hevo Data, Snowflake and dbt.

Three CSV datasets containing customers, orders and
payments are loaded into a PostgreSQL database.

Hevo replicates the data into Snowflake using logical
replication. dbt transforms the raw data into a
customer-level analytical table.

## Architecture

CSV Files
    |
    v
PostgreSQL (Docker)
    |
    v
TCP Tunnel
    |
    v
Hevo Data (Logical Replication)
    |
    v
Snowflake (Raw Data)
    |
    v
dbt (Transformation and Testing)
    |
    v
Snowflake (Customers Table)

## Technologies Used

- Docker
- PostgreSQL 16
- Hevo Data
- Snowflake
- dbt Core
- Python
- Git and GitHub
- Pinggy TCP Tunnel

## Source Data

| Table | Initial Row Count |
|---|---:|
| raw_customers | 100 |
| raw_orders | 99 |
| raw_payments | 113 |
| Total | 312 |

## Data Ingestion

PostgreSQL runs locally inside a Docker container.

Logical replication is enabled using PostgreSQL WAL.
A dedicated replication user provides Hevo with the
required database access.

A temporary TCP tunnel enables Hevo to connect to
the local PostgreSQL instance.

Hevo replicates historical and incremental data
into Snowflake.

## dbt Transformation

The customers model combines the three source tables
to produce one record per active customer.

The final model contains:

- customer_id
- first_name
- last_name
- first_order
- most_recent_order
- number_of_orders
- customer_lifetime_value

Orders and payments are aggregated separately to
prevent duplicate order counting.

LEFT JOINs retain customers without orders.

Hevo soft-deleted records are excluded using the
__HEVO__MARKED_DELETED metadata column.

Customer lifetime value represents the sum of
associated non-deleted payments, without additional
refund or order-status adjustments.

## Prerequisites

- Python and pip
- Git
- Access to a Snowflake account
- Source tables replicated into Snowflake
- Snowflake RSA key-pair authentication
- A valid dbt connection profile

## Setup Instructions

Clone this repository and navigate to the project
directory.

Create a Python virtual environment:

    python3 -m venv dbt-env
    source dbt-env/bin/activate

Install dependencies:

    python -m pip install -r requirements.txt

Create a dbt profile outside the repository at:

    ~/.dbt/profiles.yml

Configure the profile using the following structure:

    hevo_dbt:
      target: dev
      outputs:
        dev:
          type: snowflake
          account: YOUR_ACCOUNT
          user: YOUR_LOGIN_NAME
          private_key_path: YOUR_PRIVATE_KEY_PATH
          role: YOUR_ROLE
          database: YOUR_DATABASE
          warehouse: YOUR_WAREHOUSE
          schema: YOUR_TARGET_SCHEMA
          threads: 4

Set the source schema:

    export HEVO_SOURCE_SCHEMA=YOUR_SOURCE_SCHEMA

Verify connectivity:

    dbt debug

Build the model and execute tests:

    dbt build

Run tests independently:

    dbt test

## Data Quality Tests

The project includes six dbt tests:

- Unique customer ID
- Non-null customer ID
- Non-null first name
- Non-null last name
- Non-null number of orders
- Non-null customer lifetime value

Order dates are allowed to be NULL for customers
who have never placed an order.

## Project Structure

    dbt_project.yml
    requirements.txt
    README.md
    .gitignore
    models/
        sources.yml
        customers.sql
        schema.yml

## Security

Database credentials, private keys, connection
profiles and tunnel endpoints are not committed
to this repository.

Snowflake authentication uses RSA key-pair
authentication.

Source schema configuration is supplied through
an environment variable.

## Limitations

The free TCP tunnel is temporary and must be
re-established when it expires.

The Hevo source connection must be updated if
the tunnel hostname or port changes.

The dbt model is materialized as a table and
must be rebuilt to reflect new source data.

