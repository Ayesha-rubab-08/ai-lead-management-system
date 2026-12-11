# AI Lead Management System

An automation system that captures leads from a WordPress contact form, scores them with AI, stores them in PostgreSQL, alerts me about hot leads, sends an AI-written auto-reply, follows up automatically, and emails a weekly summary.

Built with **n8n**, **Google Gemini**, **PostgreSQL (Docker)**, **WordPress + Contact Form 7** and **Gmail**.

## The problem

Small agencies and freelancers lose leads because enquiries sit in an inbox unanswered, nobody knows which lead is worth replying to first, and follow-ups are forgotten. This project automates the first response, the prioritisation and the follow-up.

## How it works

```
WordPress form (Contact Form 7)
        |
        v
n8n webhook  ->  Gemini scores the lead (hot / warm / cold + short summary)
        |
        v
Validation (Code node)  ->  PostgreSQL upsert (one row per email)
        |
        v
   category = hot ?
     |-- yes --> Gmail alert to me
     |            -> Gemini writes a short reply
     |            -> reply email sent
     |            -> replied_at + status = replied saved in the database
     |-- no  --> stored only
```

Two more workflows run on a schedule:

- **Lead Follow-up** (daily, 4 pm): finds hot leads that got a reply 2+ days ago and have not been followed up, asks Gemini to write a short follow-up, sends it, and saves `followup_sent_at` and `status = followed_up`.
- **Weekly Lead Report** (Monday, 4 pm): counts leads from the last 7 days (total, hot/warm/cold, replied, followed up, average reply time) and emails the summary to me.

## Screenshots

| | |
|---|---|
| Lead Intake workflow | ![Lead Intake](screenshots/01-lead-intake-workflow.png) |
| Lead Follow-up workflow | ![Lead Follow-up](screenshots/02-follow-up-workflow.png) |
| Weekly Lead Report workflow | ![Weekly Report](screenshots/03-weekly-report-workflow.png) |
| Hot lead alert email | ![Hot lead alert](screenshots/04-hot-lead-alert.png) |
| AI-written reply | ![AI reply](screenshots/05-ai-reply.png) |
| Duplicate-proof upsert | ![Duplicate proof](screenshots/06-duplicate-proof.png) |

## What I tested

- Submitting the WordPress form creates a row in PostgreSQL through the n8n webhook.
- Sending the same email twice does **not** create a second row. The existing row is updated (upsert on the unique `email` column).
- Gemini classified clear, specific enquiries with a budget and a start date as **hot** (scores between 80 and 95 in my tests) and a vague enquiry without budget or timeline as **cold** (score 10).
- Hot leads trigger a Gmail alert and an AI-written reply that thanks the lead by first name, mentions their need, promises a response within 24 hours and does not promise prices or dates.
- After the reply, the database row shows `status = replied` and a `replied_at` timestamp.
- The follow-up workflow picked up an eligible lead, sent the email and updated `status = followed_up` and `followup_sent_at`.
- The weekly report email matched the numbers returned by the SQL query.

Note: AI scoring is not perfectly repeatable. The same kind of input can get slightly different scores between runs (for example 85 once and 80 another time), so the score is a guide, not an exact measurement.

## Tech stack

| Part | Tool |
|---|---|
| Orchestration | n8n (self-hosted, Docker) |
| AI | Google Gemini (Basic LLM Chain) |
| Database | PostgreSQL 16 in Docker Compose |
| Form | WordPress + Contact Form 7 |
| Glue code | Code Snippets plugin (PHP) |
| Email | Gmail node in n8n |

## Database

Table `leads`: `id`, `name`, `email` (UNIQUE), `phone`, `service`, `message`, `category`, `score`, `ai_summary`, `status`, `created_at`, `replied_at`, `followup_sent_at`.
`category` and `score` have CHECK constraints. The table is defined in `schema.sql`.

## Setup

1. Clone the repository, copy `.env.example` to `.env` and set your own Postgres password (the `.env` file is git-ignored).
2. Start PostgreSQL: `docker compose up -d` (the container is published on `127.0.0.1:5433`).
3. Create the `leads` table from `schema.sql`. In PowerShell:
   `Get-Content schema.sql | docker exec -i leads-postgres psql -U leads_user -d leads_db`
4. Start n8n and create credentials for PostgreSQL, Gmail and Google Gemini.
5. Import the three files from `workflows/` into n8n:
   - `lead-intake.json`
   - `lead-followup.json`
   - `weekly-report.json`
6. Replace `YOUR_EMAIL@example.com` with your own address in the Gmail nodes and in the `reply_to` field of the Edit Fields nodes.
7. In n8n, select your credentials in every Postgres, Gmail and Gemini node, set the workflow timezone and publish the three workflows.
8. In WordPress, install **Contact Form 7** and **Code Snippets**, create a form titled `Lead Form` with the fields `your-name`, `your-email`, `your-phone`, `your-service`, `your-message`, and add a snippet that posts the submitted data as JSON to the n8n production webhook `/webhook/lead-intake` (hook: `wpcf7_before_send_mail`).

## Safety choices

- **Prompt-injection guard:** lead text is wrapped in `<lead>` tags and the prompt tells the model to treat it as data only.
- **No invented promises:** reply prompts forbid prices, dates or anything not stated.
- **Test mode:** replies to addresses ending in `@example.com` are redirected to my own inbox, so test leads never email real people.
- **Reports and follow-ups skip test leads** (`email NOT LIKE '%@example.com'`).
- **Secrets stay out of Git:** passwords live in `.env`, and the exported workflow files were checked for keys and tokens before committing.

## Limitations

- n8n runs on my laptop in Docker. Scheduled workflows only run while the laptop is on and Docker is running. A server or VPS would fix this.
- The alert, auto-reply and follow-up apply to **hot** leads only. Warm and cold leads are stored but get no automatic email.
- Contact Form 7's own mail is skipped on purpose, because local WordPress has no mail server and the lead is delivered through n8n instead.
- Scoring depends on the AI model and can vary slightly between runs.

## Possible next steps

- Add a branch for warm leads (for example a softer reply or a weekly digest).
- Deploy n8n and PostgreSQL on a small server so schedules run 24/7.
- Send the alert to Slack or WhatsApp as well as Gmail.
- Style the WordPress form to match a real client site.
