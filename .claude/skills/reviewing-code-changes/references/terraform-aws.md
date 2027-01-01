# Terraform and AWS change checklist

Review the code and, when available, the plan output (`terraform plan`). A screening pass; a dedicated infrastructure review goes deeper.

- **Destructive changes:** resources replaced or destroyed in the plan, especially databases, buckets, queues and stateful volumes; `prevent_destroy` and deletion protection; data that would be lost.
- **IAM and access:** wildcard actions or resources, new trust relationships, roles shared across accounts, instance and task roles broader than the workload needs, public access to buckets, snapshots or endpoints.
- **Network:** security group rules open to `0.0.0.0/0`, new public subnets or addresses, changed routing, ports exposed that need not be.
- **Blast radius:** changes to shared modules or accounts, many environments changed by one edit, state or provider version changes.
- **Cost:** new always-on resources, instance sizes, NAT gateways, data transfer, log retention, provisioned capacity.
- **Reliability:** single points of failure, health checks, backups and retention, multi-zone settings, timeouts and scaling limits.
- **Hygiene:** secrets not in code or state where avoidable, tags, naming, encryption at rest and in transit, pinned provider and module versions, variables with validation.
- **Rollout:** ordering dependencies, changes that need a maintenance window, how to roll back.
