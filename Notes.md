# BidNile Assignment Notes

## 1. Schemas, Tables, and Why
- **Identity (`City`, `Member`, `Wallet`, `Warehouse`, `Employee`):** Groups user accounts, referrals, wallets, physical hubs, and staff together so identity and operational hub records stay separated from trading activity.
- **Catalog (`Category`, `Item`, `ItemPhoto`):** Groups merchandise hierarchy, listed items (including JSON specifications), and item photos.
- **Auction (`Auction`, `Bid`):** Groups timed auction listings and bidding history (`AuctionFollower` starts here and moves in step 3.12).
- **Marketing (`AuctionFollower` after 3.12):** Created in step 3.12 to own user engagement and followed-auction tracking.

## 2. Relationships and How They Were Mapped
- **1:1:** `Member`–`Wallet` and `Member`–`Employee` — `MemberId` / `EmployeeId` acts as both `PK` and `FK` to `Member.MemberId`.
- **1:N:** `City` → `Member`/`Warehouse`, `Warehouse` → `Employee`, `Category` → `Item`, `Member` → `Item` (seller/inspector), `Item` → `Auction`, `Auction`/`Member` → `Bid` — `FK` placed on the child ("many") table pointing to the parent `PK`.
- **M:N:** `Member`–`Auction` via `AuctionFollower` — junction table with composite `PK (MemberId, AuctionId)` and `FK`s to both entities.
- **Recursive:** `Member.InvitedByMemberId` → `Member.MemberId` (referrals) and `Category.ParentCategoryId` → `Category.CategoryId` (category tree) — self-referencing `FK`s.
- **Circular:** `Warehouse.ManagerEmployeeId` → `Employee.EmployeeId` and `Employee.WarehouseId` → `Warehouse.WarehouseId` — mutual references between warehouse and staff records.
- **Weak Entity:** `ItemPhoto` — identified by `(ItemId, Position)` (`Position` 1–20) and deleted automatically (`ON DELETE CASCADE`) when its parent `Item` is deleted.

## 3. Data Type Choices
- **`UNIQUEIDENTIFIER` for members:** Mobile clients generate GUIDs offline before requests reach the server, preventing collisions without central sequence locks.
- **`BIGINT` for bids:** Hundreds of millions of bids per year will exceed a 32-bit `INT` (~2.14B) within a few years.
- **`FLOAT` for GPS:** Latitude and longitude are approximate coordinate measurements (`-90..90`, `-180..180`).
- **`DECIMAL` for money:** Balances, hold amounts, auction prices, and commission percentages require exact base-10 arithmetic without floating-point rounding drift.
- **`DATETIMEOFFSET` for auctions:** Auctions span multiple time-zone offsets (`+02:00`, `+03:00`, `+04:00`) and must retain their offset explicitly.

## 4. Why Circular Foreign Keys Are Not Inside `CREATE TABLE`
`Warehouse` references `Employee` (`ManagerEmployeeId`) and `Employee` references `Warehouse` (`WarehouseId`). Adding foreign keys via `ALTER TABLE` in step 3.1 after all tables exist avoids circular creation/ordering issues during table creation.

## 5. Table Population Order and Why
1. `[Identity].City`
2. `[Identity].Member`
3. `[Identity].Wallet`
4. `[Identity].Warehouse`
5. `[Identity].Employee` (then update `ManagerEmployeeId` on `Warehouse`)
6. `Catalog.Category`
7. `Catalog.Item`
8. `Catalog.ItemPhoto`
9. `Auction.Auction`
10. `Auction.Bid`
11. `Marketing.AuctionFollower` (after moving in 3.12)

Parent tables must be populated before child tables so every foreign key references an existing row.

## 6. Errors in 3.6 and 3.11 and How They Were Fixed
- **3.6:** Changing `MaxItems` to `SMALLINT` (max 32,767, fitting 30,000) is blocked while a check constraint depends on the column/definition, so dropping the existing check constraint, altering the column to `SMALLINT`, and adding `CK_Warehouse_MaxItems` (`MaxItems > 0`) resolves it.
- **3.11:** Dropping `IsVerified` fails while its default constraint (`DF_Member_IsVerified`) is attached, so adding `VerifiedAt`, dropping `DF_Member_IsVerified`, and then dropping `IsVerified` resolves it.

## 7. Task 5 Hand Trace for `[1, 2, 3, 4]`
- **Input (`nums`):** `[1, 2, 3, 4]`
- **`prefix` values:**
  - Index `0`: `1`
  - Index `1`: `1`
  - Index `2`: `2`
  - Index `3`: `6`
- **`suffix` values:**
  - Index `0`: `24`
  - Index `1`: `12`
  - Index `2`: `4`
  - Index `3`: `1`
- **Result (`prefix[i] * suffix[i]`):** `[24, 12, 8, 6]`