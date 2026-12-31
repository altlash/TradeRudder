# AWS and CloudWatch

Investigation in AWS is **read-only** unless the user approves otherwise. Use the AWS CLI or connector the project provides, with the profile and region the user names.

**Get the evidence**
- Pin down the time window and the identifiers first (request id, correlation id, user, resource id). Convert time zones carefully.
- CloudWatch Logs Insights: filter by the identifier or by error level in the window, then widen around the first error, not the loudest one. Look at what happened just before the first error.
- Compare the failing instance, task or function with a healthy one.
- Check what changed: recent deployments, task definition and image versions, configuration and secret changes, infrastructure changes (look in the Terraform history), scaling events.
- ECS: stopped task reasons, health check results, container exit codes, out-of-memory kills. RDS: events, connection counts, slow query log, parameter changes. Load balancers: target health, 5xx by target versus by the balancer. Lambda or Kinesis: iterator age, throttles, dead-letter queues.
- Check limits and quotas, IAM and security-group denials (they often look like timeouts), and clock or time-zone differences between services.

**Habits**
- Write down each query you ran and what it showed; the record goes in your final message.
- If logs do not contain what you need, say what to log and where; do not add logging to a production service without approval.
