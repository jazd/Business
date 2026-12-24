---
name: business-multi-tenant
description: >
  Implement several shops in one Business database. The schema holds the shop
  on Individual.id. Procedures and Bash scripts do not set it. Use when a
  second shop needs its own accounts, books, site, pages, formats, campaign
  runs, or part notes. Triggers: multi-tenant, second shop, Site.owner,
  IndividualAccount, IndividualContent, IndividualCampaign, IndividualFormat,
  BookName.individual, CampaignRun.
user-invocable: true
metadata:
  short-description: "Implement several shops in one database"
---

# Several shops in one database

Read **`docs/multi-tenant.md`** and follow it. That file is how several shops share one database.

`Individual.id` is the shop. A null shop column, and a link table with no open row, means every shop shares that row. Procedures and Bash scripts do not set the shop. Your program sets it, and your queries filter to that shop. Views return every shop.

Do not post two shops to one account. `JournalEntry` stores the account id. A shop's campaign counts are `CampaignEvent` rows for the `CampaignRun` whose `individual` is that shop. `CampaignEvent.individual` is the recipient.
