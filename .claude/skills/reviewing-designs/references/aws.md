# AWS overlay

Apply when the design uses AWS. Turn each item into a question only where the design touches it.

- **Accounts and access:** Which account holds each resource? Which roles cross accounts, and are they least privilege? What do service control policies or permission boundaries already forbid?
- **ECS and EC2:** Task sizing and autoscaling signals; health checks and graceful shutdown; deployment circuit breaker or rollback; anything that must run once (scheduled jobs, consumers) when several tasks run at once; instance patching and replacement.
- **RDS:** Connection limits against the pool size and the number of tasks; Multi-AZ and failover behavior; backup and point-in-time restore; storage growth; migration locks on large tables; read load that belongs on a replica.
- **Kinesis and streaming:** Shard throughput against the expected rate; partition key and ordering needs; consumer lag and an alarm on iterator age; stream retention against the replay window you would need; duplicates under at-least-once delivery; poison records and a dead-letter path.
- **Queues and events (SQS, SNS, EventBridge):** Visibility timeout against processing time; redelivery and idempotency; dead-letter queues and who watches them.
- **Storage (S3 and others):** Lifecycle and retention rules, encryption, public access, versioning and delete protection.
- **Observability:** Alarms on the symptoms that matter, log retention, dashboards, who is notified and how.
- **Secrets and config:** Where secrets live, how they rotate, and that they never appear in logs or plans.
- **Infrastructure as code:** What is the blast radius of one apply? State location and locking; drift; how a bad change is reverted.
- **Cost traps:** NAT gateway data processing, cross-AZ and cross-region transfer, log ingestion volume, idle or oversized resources, costs that scale with device count.
- **Telemetry and IoT:** Volume math (devices times messages per device times size); late, duplicated and out-of-order data; device clock skew; how silence from a device is told apart from an outage on our side.
