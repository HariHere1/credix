# CREDIX backend

This folder contains the initial Supabase/Postgres backend foundation. The migration creates the role and department model, academic cycles and rules, student-advisor assignments, certificate metadata, review history, point ledger, audit events, row-level access policies, and a private certificate storage bucket.

## Security defaults

- New Auth users receive a `pending` profile with no app role. A name from Auth metadata is display-only and cannot grant access.
- Student, advisor, and admin roles are provisioned by a trusted administrator or server-side workflow. The client must never write its own role, account status, advisor assignment, review decision, points, or audit event.
- Students may insert only their own submitted certificate metadata and upload under their own UUID folder. They cannot update or delete submissions through the client.
- Advisors and admins read student records through active advisor assignments or admin department scope. Admin roles are super admin, department admin, and auditor.
- Clients cannot directly update submissions or insert review, points, or audit rows. The `review_certificate` RPC delegates to a hardened function in the unexposed `private` schema; it validates reviewer scope, locks the student while checking caps, and writes the status, decision, point award, and audit event atomically.
- Role provisioning, account activation, and advisor assignment still require a trusted server/admin workflow. Never grant those operations to the client directly.

## Apply locally

Install the Supabase CLI, then run `supabase start` from the repository root. Apply migrations with `supabase db reset`. The local API, database, and Storage endpoints and local development keys are printed by `supabase start`.

Before linking or pushing to a hosted project, create that project and review the migration and its access policies. Never place a Supabase secret/service-role key in Flutter or commit it to this repository.

## Next backend steps

1. Define the college roster and secure student registration/provisioning process.
2. Add a secure transaction for roster-based student registration, account activation, and advisor assignment.
3. Add the remaining submission lifecycle operations, including resubmission, reopening, revocation, and any approved automated-review policy.
4. Add scoped RPCs for dashboards and exports, then connect the Flutter repositories and authentication flows.
