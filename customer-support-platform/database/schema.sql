-- AI Customer Support Operations Platform
-- Reconstructed from the live Supabase schema inspected on 2026-12-30.
-- Review project-specific policies and grants before applying elsewhere.
create extension if not exists pgcrypto;

create table if not exists public.support_tickets (
 id uuid primary key default gen_random_uuid(),
 source text not null check (source in ('gmail','webhook')),
 source_message_id text not null,
 customer_name text,
 customer_email text not null,
 subject text,
 message text not null,
 category text,
 priority text,
 sentiment text,
 ai_summary text,
 suggested_reply text,
 assigned_team text,
 status text not null default 'NEW' check (status in ('NEW','PROCESSING','PENDING_APPROVAL','APPROVED','REJECTED','SENT','CLOSED','NEEDS_HUMAN_REVIEW','FAILED')),
 sla_due_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint support_tickets_source_message_unique unique (source, source_message_id)
);
create index if not exists support_tickets_customer_email_idx on public.support_tickets(customer_email);
create index if not exists support_tickets_status_created_idx on public.support_tickets(status, created_at desc);

create table if not exists public.ticket_events (
 id uuid primary key default gen_random_uuid(),
 ticket_id uuid not null references public.support_tickets(id) on delete cascade,
 event_type text not null,
 details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);
create index if not exists ticket_events_ticket_created_idx on public.ticket_events(ticket_id, created_at desc);

-- Reserved for a future token-based approval UI. The live workflow uses Gmail send-and-wait.
create table if not exists public.approval_requests (
 id uuid primary key default gen_random_uuid(),
 ticket_id uuid not null references public.support_tickets(id) on delete cascade,
 token_hash text not null unique,
 status text not null default 'PENDING' check (status in ('PENDING','APPROVED','REJECTED','EXPIRED')),
 expires_at timestamptz not null,
 used_at timestamptz,
 created_at timestamptz not null default now()
);
create index if not exists approval_requests_ticket_idx on public.approval_requests(ticket_id);

create table if not exists public.ticket_deliveries (
 id uuid primary key default gen_random_uuid(),
 ticket_id uuid not null references public.support_tickets(id) on delete cascade,
 idempotency_key text not null unique,
 recipient text not null,
 subject text not null,
 body text not null,
 status text not null default 'PENDING' check (status in ('PENDING','CLAIMED','SENT','FAILED','UNKNOWN')),
 provider text not null default 'gmail',
 provider_message_id text,
 attempt_count integer not null default 0 check (attempt_count >= 0),
 last_error text,
 claimed_at timestamptz,
 sent_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 recovery_alerted_at timestamptz,
 constraint ticket_deliveries_ticket_key_unique unique (ticket_id, idempotency_key)
);
create index if not exists ticket_deliveries_status_created_idx on public.ticket_deliveries(status, created_at);
create index if not exists ticket_deliveries_stale_claims_idx on public.ticket_deliveries(status, claimed_at)
 where status = 'CLAIMED' and recovery_alerted_at is null;

create or replace function public.claim_ticket_delivery(p_delivery_id uuid)
returns setof public.ticket_deliveries language sql as $$
 update public.ticket_deliveries
 set status='CLAIMED', claimed_at=now(), attempt_count=attempt_count+1, updated_at=now()
 where id=p_delivery_id and status='PENDING'
 returning *;
$$;

alter table public.support_tickets enable row level security;
alter table public.ticket_events enable row level security;
alter table public.approval_requests enable row level security;
alter table public.ticket_deliveries enable row level security;
revoke all on public.support_tickets, public.ticket_events, public.approval_requests, public.ticket_deliveries from anon, authenticated;
grant all on public.support_tickets, public.ticket_events, public.approval_requests, public.ticket_deliveries to service_role;
revoke all on function public.claim_ticket_delivery(uuid) from public, anon, authenticated;
grant execute on function public.claim_ticket_delivery(uuid) to service_role;
