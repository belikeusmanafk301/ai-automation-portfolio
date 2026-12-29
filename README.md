# Muhammad Usman Shahid — AI Automation Portfolio

I build practical AI-powered automation systems that help businesses handle enquiries, customer support, and repetitive operations more reliably.

## Featured project: AI Customer Support Operations Platform

A multi-channel support workflow built with **n8n, Supabase, Google Gemini, and Gmail**.

It accepts support requests from a Gmail label or authenticated webhook, validates and deduplicates them, classifies tickets with AI, asks a human to approve the suggested reply, and sends only approved replies. A database outbox and atomic delivery claim reduce duplicate-send risk. Separate workflows alert an operator about workflow errors and stale deliveries.

### Core capabilities

- Gmail and authenticated HTTP webhook intake
- Required-field validation and duplicate ticket prevention
- AI classification: category, priority, sentiment, summary, suggested reply
- Human approval before any customer-facing reply
- Supabase ticket records and event audit trail
- Idempotent outbound delivery record and atomic claim
- Recovery alert for stale claimed deliveries; no blind automatic resend
- Workflow-level incident email alerts

**Technology:** n8n, Supabase/PostgreSQL, REST API, Google Gemini, Gmail, JavaScript.

### Workflow exports

- [Main customer-support workflow](customer-support-platform/workflows/ai-customer-support.json)
- [Production error handler](customer-support-platform/workflows/production-error-handler.json)
- [Delivery recovery monitor](customer-support-platform/workflows/delivery-recovery-monitor.json)
- [Database schema and function](customer-support-platform/database/schema.sql)

### Live n8n workflows

- [Main workflow](https://gohighlevelllllll.app.n8n.cloud/workflow/AVr5BTRsHvjTwdVA)
- [Production error handler](https://gohighlevelllllll.app.n8n.cloud/workflow/0EfrudFUkNRsM77m)
- [Delivery recovery monitor](https://gohighlevelllllll.app.n8n.cloud/workflow/rHdjvtaRS5MbruaB)

### Architecture

~~~mermaid
flowchart TD
 A[Gmail Support Label] --> C[Normalize Request]
 B[Authenticated Webhook] --> C
 C --> D[Validate Required Fields]
 D --> E[Create Ticket and Deduplicate]
 E --> F[Gemini AI Classification]
 F --> G[Save Ticket Analysis]
 G --> H[Human Approval in Gmail]
 H -->|Reject| I[Record Rejection]
 H -->|Approve| J[Create Outbox Delivery]
 J --> K[Atomic Delivery Claim]
 K -->|Claim acquired| L[Send Gmail Reply]
 L --> M[Mark Delivery and Ticket Sent]
 M --> N[Write Audit Event]
 O[Error Trigger] --> P[Email Incident Alert]
 Q[10-minute Schedule] --> R[Find Stale Claims]
 R --> S[Alert Operator and Mark UNKNOWN]
~~~

### How the system works

1. **Intake:** Gmail polls the Support label for unread messages every minute. The webhook accepts authenticated POST requests.
2. **Normalize and validate:** both sources are converted to a common ticket shape. Missing customer email or message is diverted away from AI and sending.
3. **Persist and deduplicate:** Supabase enforces uniqueness on the pair (source, source_message_id). Duplicate requests stop before classification.
4. **Classify:** Gemini returns JSON. A Code node strips optional Markdown fences, parses JSON, and constrains category, priority, and sentiment to allowed values.
5. **Human review:** Gmail sends an approval request. The workflow does not send a customer reply unless the approver selects **Approve & Send**. Rejection is recorded.
6. **Outbox and send:** an immutable reply snapshot is inserted using a ticket-scoped idempotency key. A Postgres function atomically changes a delivery from PENDING to CLAIMED. Only the successful claimant reaches Gmail.
7. **Reconcile:** after provider confirmation, the Gmail message ID and sent state are saved. If the provider send succeeds but the database update fails, reconcile against Gmail Sent before any retry.
8. **Monitor:** the recovery monitor checks every 10 minutes for claims older than 10 minutes, alerts the operator, and changes them to UNKNOWN. It never automatically resends.

### Database tables

| Table | Purpose |
|---|---|
| support_tickets | Customer request, AI analysis, assignment and lifecycle status |
| ticket_events | Audit history for ticket events |
| ticket_deliveries | Outbound reply snapshot, idempotency key, provider ID, attempts and recovery state |
| approval_requests | Reserved for a future token-based approval UI; not used by the current Gmail approval workflow |

Row Level Security is enabled on all four public tables. The current design uses server-side credentials; anon and authenticated table access is revoked, with service-role access used by the automation. Never put a Supabase service-role key in a browser or public repository.

### Setup and deployment

The JSON exports intentionally omit credential bindings. When importing into another n8n instance, create and bind credentials for:

- Gmail OAuth2 (intake, approval, customer reply, and operator alerts)
- Google Gemini API
- Supabase REST API (server-side service-role-backed credential)
- Webhook Header Auth (a strong secret stored in n8n credentials)

Set the support Gmail label to Support. The webhook is a POST endpoint at:

~~~text
https://gohighlevelllllll.app.n8n.cloud/webhook/customer-support-intake-v2
~~~

Example request body (send the configured authentication header from your trusted server; do not commit its value):

~~~json
{
  "source_message_id": "crm-event-unique-id",
  "customer_name": "Jane Example",
  "customer_email": "jane@example.com",
  "subject": "Unable to access my account",
  "message": "I cannot sign in after resetting my password."
}
~~~

The header name is configured as x-support-secret. Its value is a secret and is not included here.

### Test evidence

Controlled tests recorded during development:

- New ticket path: AI classification, human approval, Gmail send, ticket/delivery SENT state, and one REPLY_SENT audit event succeeded.
- Duplicate replay: skipped before AI and approval.
- Rejected approval: ticket rejection and audit event recorded; no customer reply sent.
- Invalid request: missing required field routed to human review; AI and send skipped.
- Delivery claim: first claim succeeded; second claim did not acquire the same delivery.
- Recovery monitor: synthetic stale claim generated one operator alert and was marked UNKNOWN; a second run did not repeat the alert.
- Final end-to-end run: Gmail provider message ID persisted, ticket and delivery marked SENT, and exactly one REPLY_SENT event recorded.

### Known limitations and honest production status

- Workflow publication and activation are confirmed in n8n. This does not by itself prove all external integrations under real customer traffic.
- The external webhook authentication handshake has not yet been independently verified with a real external HTTP client.
- Real Gmail Support-label intake and the production Error Trigger failure path still need live validation.
- Concurrency/load testing and controlled failure-injection testing remain outstanding.
- Email delivery cannot be mathematically exactly-once across Gmail and PostgreSQL because they do not share a transaction. The outbox/claim design reduces duplicates and requires reconciliation for ambiguous outcomes.
- The current approval destination is a configured operator Gmail address. Change it before deploying for another business.
- This is a working portfolio project, not a certified or independently audited production service.

## Other projects

- **High Volume AI Lead Engine** — webhook-based lead intake, validation, deduplication, Gemini qualification, routing and Gmail draft generation.
- **AI Lead Follow-Up System** — scheduled follow-up processing with due-date checks and tracking.
- **AI Email Management System** — AI-assisted email triage and human-reviewed reply drafting.
- **AI Appointment Booking System** — email-driven booking workflow with calendar integration and confirmation logic.

## Skills and tools

- n8n workflow automation
- REST APIs, HTTP methods, authentication and webhooks
- Supabase and PostgreSQL
- JavaScript for workflow logic and data transformation
- LLM integration and structured AI output handling
- Human-in-the-loop design, idempotency, audit logs and recovery workflows
- Git and GitHub

## Contact

For automation projects or collaboration, connect with me on [LinkedIn](https://www.linkedin.com/in/muhammad-usman-shahid-533602452/).
