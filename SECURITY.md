# Security

Brickworks is a web app at [brickworks.diy](https://brickworks.diy), the small
API behind it (accounts, sign-in by emailed code and with orangecheck, the
gallery, and the connector that lets an AI app build in a person's tab), and the
code in this repository.

## Reporting a vulnerability

Report it privately, through GitHub:
**[Report a vulnerability](https://github.com/Xaxis/brickworks/security/advisories/new)**.
Please do not open a public issue, a pull request or a discussion for it.

Say what you found, where (a URL, an `/api/` route, a file and line), the steps
that show it, and what someone could do with it. The report is seen only by you
and the maintainer until an advisory is published, and the advisory can credit
you.

## In scope

- brickworks.diy, the web app at `/app`, and every route under `/api/`.
- Sign-in: emailed codes, sessions, sign in with orangecheck, and the OAuth
  endpoints an AI app signs in through (`/.well-known/oauth-*`, `/oauth/*`).
- The connector (`/api/mcp`) and its relay to a person's open tab.
- The code in this repository, including the desktop app built from it.

## Out of scope

- The services Brickworks runs on (Supabase, Vercel, Resend, Anthropic,
  orangecheck): report a fault in one of them to its maker.
- Denial of service, load or volume testing, and spam.
- Social engineering of people or of the maintainer.

## While you test

- Use accounts of your own. Never read, change or delete another person's
  account, models or messages; if you reach someone else's data, stop there and
  report what you saw.
- Keep automated requests slow and few.
- Give a fix time to go live before you publish.

## Not a vulnerability

- The Supabase URL and publishable key in the web build. They are public by
  design; row-level security in the database decides what each request may do.
- Keys in tests and tools such as `sk-ant-…probe…`, `whsec_…` and `adm_…`.
  They are stand-ins, made for local checks, and open nothing.
