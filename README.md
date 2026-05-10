# master_org — Streaming Media SaaS Modernization Bundle

JarvisX test artifact bundle (mix complexity, 29 files).

Stack:
- Database: Snowflake
- Code: Scala 2.13 / Akka + Spark
- Workflows: Informatica PowerCenter 10.5
- DDL: Snowflake schema with VARIANT + clustering

Domain: streaming media SaaS — subscribers, content catalog, view sessions,
recommendations, ad impressions, billing, churn signals, content rights.

Layout:
- sql/        Snowflake SQL (10) — easy / medium / complex incl. schema-driven
- code/       Scala services (8)
- workflows/  Informatica mappings (8)
- ddl/        Snowflake CREATE TABLE / cluster keys (2)
