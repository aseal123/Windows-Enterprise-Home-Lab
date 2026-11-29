# Phase 6: Ticketing with Jira Service Management

**Skills shown:** ticketing systems, help desk workflow (queues, request types, priorities, SLAs, internal notes, knowledge base)

Jira Service Management (JSM) is Atlassian's help desk tool, used by a lot of companies. The **Free plan** allows up to 3 agents, which is plenty for the lab. It runs in the cloud, so there is no server to build: you use it from CLIENT01's browser, the same way most help desk techs use ServiceNow, Freshservice or Jira at work.

The ideas here (queues, request types, priorities, SLAs, assigning, internal notes vs replies, closing with a resolution) are the same in every ticketing system, so this is what to talk about in interviews.

## Before you start

- Do this from **CLIENT01** (Phase 5 done), so it is part of the lab. It reaches the internet through pfSense.
- Plans change, so check the Atlassian pricing page when you get here and confirm Jira Service Management still has a **Free** plan. It should not ask for a payment method. If it does, stop and read the terms first.
- Sign up with your own email. Pick a site name that is clearly a lab, like `yourname-lab.atlassian.net`. **Never put your email or the site address in screenshots you commit.**

## 1. Create the service project

1. Go to the Atlassian website, choose **Jira Service Management**, and pick the **Free** plan
2. Create a project from the **IT service management** template
3. Name it `LAB IT Help Desk`, key `LAB` (tickets will be numbered `LAB-1`, `LAB-2` and so on)

Screenshot the empty project. Save as `screenshots/06-ticketing/project-created.png`.

## 2. Set it up like a real help desk

The menus move around between Jira versions. If something is not exactly where this says, look in **Project settings** or search the Atlassian help pages for the feature name.

| Area | What to set up |
|---|---|
| Project settings > Request types | Keep or create: **Get IT help**, **Account / password**, **Hardware**, **Software**, **Network / internet**, **File share access**, **New hire / offboarding** |
| Project settings > Request types | Remove the ones you will not use, so the portal stays simple |
| Queues | The template already has queues like "All open" and "Assigned to me". Add one called `High priority` that shows open tickets with priority High or Highest |
| SLAs | Check the built in **Time to first response** and **Time to resolution** goals. Set first response to 4 hours and resolution to 8 hours for normal tickets, 1 hour and 4 hours for High |
| People | You are the admin and an agent. Optional: invite a second "Tier 2" agent with another email you own, so you can practise escalating |

Screenshot the request types list and the SLA settings.

## 3. Customers (your fake employees)

Customers are the people who raise tickets. Use the same fake employees as Active Directory (`scripts/users.csv`) so the tickets match the lab.

- **Customers > Add customers**: add two or three, using made up addresses like `jsmith@lab.internal`
- These addresses do not receive email, and that is fine. You will raise their tickets yourself with **Raise a request on behalf of** (next section)

## 4. Knowledge base

Real help desks write short how to articles so users can fix common problems themselves.

- If the project offers a **knowledge base** (it uses Confluence, which also has a free plan), turn it on and write 2 short articles, for example "How to map the S: drive" and "How to reset your password"
- If your plan does not include it, write the 2 articles as Markdown files in this repo under `docs/kb/` instead. The skill is the writing, not the tool

Also write 3 reply templates you can paste into tickets (Jira calls them **canned responses** if your plan has them, otherwise keep them in a note): "Password reset complete", "Need more information", "Ticket resolved, please confirm".

## 5. How to use it for the rest of the lab

From now on, **every task is a ticket**:

1. Raise the ticket **on behalf of** the fake employee (for example Jordan Smith) with the right request type
2. Assign it to yourself and set the priority
3. Add **internal notes** as you troubleshoot: what you checked and the commands you ran. Internal notes are only seen by agents
4. **Reply to the customer** in plain language. Replies are seen by the user
5. Resolve it with a clear resolution

Then write the interesting ones up in this repo's `tickets/` folder using [the template](../templates/ticket-writeup.md). Screenshot the full ticket for each write-up, with your email and site address cropped out.

**Internal note vs reply** is a classic interview question. Internal notes are for the tech team (technical detail). Replies go to the user (plain language, no jargon, what happens next).

## 6. First test ticket

Do one end to end now so you know the flow:

1. Raise `LAB-1` on behalf of a customer: "Can you add me to the Sales shared folder?" (request type: File share access)
2. Add an internal note: "Checked AD, user is not in GG-Sales"
3. On DC01 or with RSAT on CLIENT01, add them to `GG-Sales`
4. Reply: "You now have access. Please sign out and back in, then open S:\Sales."
5. Resolve it

Screenshot the finished ticket.

## Done when

- [ ] Jira Service Management project `LAB IT Help Desk` created on the Free plan
- [ ] Request types, a High priority queue, and SLA goals set up
- [ ] Customers added with fake `@lab.internal` addresses
- [ ] Two knowledge base articles and three reply templates written
- [ ] First test ticket raised, worked and resolved end to end
- [ ] Screenshots (no email or site address showing), journal entry
