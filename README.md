# AI Lead Management System

## Problem
Small businesses get leads from their website contact form, but they reply late or forget to follow up, and lose customers.

## Solution
An automated system that receives each lead, scores it with AI, saves it in a database, alerts the owner for hot leads, and sends follow-ups automatically.

## Planned flow
1. WordPress contact form
2. Webhook triggers an n8n workflow
3. Gemini classifies and scores the lead (hot / warm / cold)
4. Lead is saved in PostgreSQL (duplicate check)
5. Hot lead: instant alert + AI auto-reply
6. Follow-up email if no reply after 2-3 days
7. Weekly summary report

## Status
Work in progress (started December 2026).
