# STRIDE prompts

Use the prompts that match the new or changed flows. Skip the rest.

## By STRIDE category
- **Spoofing:** Can someone pretend to be another user, service or device? How is each caller authenticated, and what happens with a missing, expired or stolen credential?
- **Tampering:** Can data be changed in transit, at rest or by a caller who should only read? Is input from any boundary validated on the server? Can a client set fields it should not?
- **Repudiation:** Could someone deny an action? Are security-relevant actions (login, permission change, data export, deletion) logged with who, what and when, and are logs protected from editing?
- **Information disclosure:** What leaks through responses, errors, logs, URLs, caches, backups, or an over-broad query? Can one tenant read another's data?
- **Denial of service:** Can one caller exhaust a shared resource (connections, queue, storage, expensive queries, file uploads, unbounded pagination or retries)?
- **Elevation of privilege:** Can a low-privilege caller reach a higher-privilege function by changing an id, a role claim, a path or a parameter, or through a broken check on a new endpoint?

## By element
- **External entity (user, partner, device):** identity proof, enrollment, revocation.
- **Process (service, function):** authorization on every entry point, what it trusts from callers, what it can reach with its own credentials.
- **Data store:** who can read and write it, encryption, backups, what else shares it.
- **Data flow:** protocol and encryption, who can observe or alter it, replay.
- **Trust boundary:** what changes across it (identity, privilege, tenant, network), and whether the check happens on the trusted side.

## AWS and IAM
- Roles and policies: wildcard actions or resources, `iam:PassRole`, roles assumable by more principals than intended, cross-account trust.
- S3: public access, bucket policies and ACLs, presigned URL lifetime and scope, encryption, access logs.
- Network: security groups open to the internet, public subnets, endpoints, private versus public database access.
- Secrets and keys: where they live (Secrets Manager, Parameter Store, environment, code), rotation, KMS key policies.
- Multi-account: who can assume roles across accounts, shared resources, blast radius of one compromised account.
- Logging: CloudTrail, VPC flow logs, who can disable them.

## Java, Spring and Hibernate
- Authentication and authorization on every controller method: method security, tenant or owner checks using the authenticated principal, not an id supplied in the path, body or query.
- Input binding: mass assignment of entity fields, validation annotations, file upload size and type, path traversal in file names.
- Injection: string-built queries (JPQL, native SQL), expression languages, deserialization of untrusted data, XML parsers.
- Error handling and logging: stack traces in responses, secrets or personal data in logs, actuator and management endpoints exposed.
- Configuration: default or hard-coded credentials, CSRF and CORS settings, session and token settings, dependency versions with known issues (see the dependency triage skill).

## React and browser
- Token storage (local storage versus cookies), session expiry, logout.
- Cross-site scripting: rendering untrusted HTML, dangerous innerHTML, URLs from data, third-party scripts.
- Authorization done only in the client (hidden buttons, route guards) without a server check.
- CORS and CSRF assumptions, secrets or keys in the bundle, exposed source maps, sensitive data in URLs or local storage, third-party dependencies and their update path.

## Terraform and CI/CD
- State: who can read or write the state (it often holds secrets), encryption and locking.
- Pipeline credentials: long-lived keys versus short-lived roles, scope of the deploy role, who can trigger deploys, pull-request builds from forks running with secrets.
- Supply chain: pinned versions, third-party actions and modules, artifact integrity.
- Drift and review: who can apply without review, whether plans are reviewed before apply (see the Terraform change review skill).
