# Several shops in one database

`Individual.id` is the shop. A name change adds another row with that same id. The current row is the one whose `nameChange` is null. Use the id, not one physical row. The id is not unique, so a link to it is not a real foreign key.

A null shop column means every shop shares that row. A link table with no open row for that parent means the same thing. `stop` null means the link is open. Set `stop` to retire it. Do not delete the row.

The procedures and the Bash scripts do not take a shop id. They create the row and leave the shop empty. Your program sets the shop on the id they return, and your queries filter to that shop. The views return every shop.

## People, bills, and prices

`IndividualAddress`, `IndividualEmail`, `IndividualPath`, and `ListIndividual` store a person's address, mailbox, path, and list membership.

A bill names its parties on `Bill.supplier`, `Bill.consignee`, `Bill.shipper`, and `Bill.carrier`. `Cargo` belongs to its bill. When two shops are the two parties, each shop sees the bill. Post the money to each shop's own accounts.

`IndividualJob.individual` is who a price schedule is for. Null on that row is a service fee. `IndividualAssemblyCost` and `IndividualAssemblyCustomerPrice` price one assembly for one individual, and for one customer. A null assembly or a null customer is the default price. A shop whose price differs has its own row.

## Books

Each shop has its own account rows. `JournalEntry` stores the account id, so two shops that post to one account share one balance. `IndividualAccount` (`individual`, `account`) is the shop for that account. One open row per account. `IndividualLedger` (`individual`, `ledger`) is the shop for that ledger. A report for one shop reads accounts with an open `IndividualAccount` for that shop.

`BookName.individual` is the shop that uses that book. Null means every shop shares that book row. A shop's own book is a separate `BookName` row with `individual` set. The accounts on that book are that shop's accounts. A journal such as Payments is shared. The entry's account and book carry the shop.

## Catalog

A part is one row per name, parent, version, and serial. Shops share that row. A serial lookup is the parent part plus the serial.

`AssemblyPart.individual` is the shop that uses that bill-of-materials line. Null means every shop uses the line. A shop with its own line has its own `AssemblyPart` row and its own `individual`.

`PartDescription.individual` and `PartPath.individual` are the shop for that text or file. Null is the shared description or the shared datasheet. A shop's own wording is another row with that shop's id. When a shop row and a null row both exist, use the shop row for that shop. Change a null row only when every shop should see the change.

## Sites, pages, and formats

`Site.owner` is the shop that owns the site. Null means the site is shared. Pages on the site are `ContentSite` rows. The same content row can sit on more than one site. One edition edit shows on every site that places it.

`IndividualContent` (`individual`, `content`, `stop`, `created`) names the shops that hold a body as their own. No open row means the content is common, including a host page or an external page. Open rows mean only those shops. Editions and elements belong to that one content row.

`IndividualFormat` (`individual`, `format`, `stop`, `created`) names the shops that use a format as their own. No open row means every shop uses that format.

## Campaigns

`IndividualCampaign` (`individual`, `campaign`, `stop`, `created`) names the shops that run a campaign. The campaign is one name, one list, and one body. No open link means every shop may run it. Open links mean those shops.

`CampaignRun.individual` is the shop that started that run. Null means the start is shared. One run is one start. A shop's start of a shared campaign is a `CampaignRun` row with that shop's id.

`CampaignEvent` stores sent, read, bounce, delivered, and returned. `CampaignEvent.run` is the start. `CampaignEvent.individual` is the recipient. A shop's counts are the events whose run has that shop on `CampaignRun.individual`. Events with a null run are not tied to one start.

## What you filter

- Accounts: open `IndividualAccount` for this shop.
- Books: `BookName.individual` is this shop, or null for the shared book.
- Sites: `Site.owner` is this shop, or null for a shared site.
- Pages: open `IndividualContent` for this shop, plus content with no open `IndividualContent` row.
- Formats: the same rule on `IndividualFormat`.
- Bill of materials: `AssemblyPart.individual` is this shop or null.
- Part text and files: `individual` is this shop or null. Use the shop row when both exist.
- Campaigns: open `IndividualCampaign` for this shop, plus campaigns with no open link.
- Campaign counts: `CampaignEvent` joined to `CampaignRun` where `CampaignRun.individual` is this shop.
