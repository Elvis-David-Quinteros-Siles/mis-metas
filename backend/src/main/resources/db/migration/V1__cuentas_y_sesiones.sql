create table users (
    id            uuid primary key,
    email         text    not null check (length(email) <= 254),
    password_hash text    not null,
    time_zone     text    not null,
    sync_revision integer not null default 0
);

create unique index users_email_unico on users (lower(email));

create table refresh_sessions (
    id             uuid primary key,
    user_id        uuid        not null references users (id) on delete cascade,
    family_id      uuid        not null,
    token_hash     text        not null unique,
    expires_at     timestamptz not null,
    rotated_at     timestamptz,
    replaced_by_id uuid,
    revoked_at     timestamptz
);

create index refresh_sessions_familia on refresh_sessions (family_id);
create index refresh_sessions_usuario on refresh_sessions (user_id);
