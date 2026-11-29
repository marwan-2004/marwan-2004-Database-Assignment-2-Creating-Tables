

CREATE DATABASE BidNile;
GO

USE BidNile;
GO




CREATE SCHEMA Core;
GO

CREATE SCHEMA Operations;
GO

CREATE SCHEMA Catalogue;
GO

CREATE SCHEMA Sales;
GO



/*------------------------------
    3.1 Country
------------------------------*/

CREATE TABLE Core.Country
(
    CountryCode CHAR(2) NOT NULL,
    NameEn VARCHAR(100) NOT NULL,
    NameAr NVARCHAR(100) NOT NULL,
    PhoneCode VARCHAR(5) NOT NULL,

    CONSTRAINT PK_Country
        PRIMARY KEY (CountryCode)
);
GO


/*------------------------------
    3.2 City
------------------------------*/

CREATE TABLE Core.City
(
    CityId INT IDENTITY(1,1) NOT NULL,
    Name NVARCHAR(60) NOT NULL,
    CountryCode CHAR(2) NOT NULL,

    CONSTRAINT PK_City
        PRIMARY KEY (CityId),

    CONSTRAINT UQ_City_Name_Country
        UNIQUE (Name, CountryCode)
);
GO


/*------------------------------
    3.3 Member
------------------------------*/

CREATE TABLE Core.Member
(
    MemberId UNIQUEIDENTIFIER NOT NULL
        CONSTRAINT DF_Member_MemberId DEFAULT NEWID(),

    FullName NVARCHAR(100) NOT NULL,
    Email VARCHAR(254) NOT NULL,
    Mobile VARCHAR(16) NOT NULL,
    NationalId VARCHAR(20) NOT NULL,

    BirthDate DATE NOT NULL,

    IsVerified BIT NOT NULL
        CONSTRAINT DF_Member_IsVerified DEFAULT 0,

    RegisteredAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Member_RegisteredAt DEFAULT SYSDATETIME(),

    CityId INT NOT NULL,

    InvitedByMemberId UNIQUEIDENTIFIER NULL,

    CONSTRAINT PK_Member
        PRIMARY KEY (MemberId),

    CONSTRAINT UQ_Member_Email
        UNIQUE (Email),

    CONSTRAINT UQ_Member_NationalId
        UNIQUE (NationalId),

    CONSTRAINT CK_Member_BirthDate
        CHECK (BirthDate <= DATEADD(YEAR, -18, GETDATE()))
);
GO


/*------------------------------
    3.4 Wallet
------------------------------*/

CREATE TABLE Core.Wallet
(
    WalletId INT IDENTITY(1,1) NOT NULL,

    MemberId UNIQUEIDENTIFIER NOT NULL,

    Balance DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_Wallet_Balance DEFAULT 0,

    HeldAmount DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_Wallet_HeldAmount DEFAULT 0,

    Currency CHAR(3) NOT NULL
        CONSTRAINT DF_Wallet_Currency DEFAULT 'EGP',

    UpdatedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Wallet_UpdatedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Wallet
        PRIMARY KEY (WalletId),

    CONSTRAINT UQ_Wallet_Member
        UNIQUE (MemberId),

    CONSTRAINT CK_Wallet_Balance
        CHECK (Balance >= 0),

    CONSTRAINT CK_Wallet_HeldAmount
        CHECK (HeldAmount >= 0 AND HeldAmount <= Balance)
);
GO


/*==============================================================
    4. OPERATIONS SCHEMA
==============================================================*/


/*------------------------------
    4.1 Warehouse
------------------------------*/

CREATE TABLE Operations.Warehouse
(
    WarehouseId INT IDENTITY(1,1) NOT NULL,

    Name NVARCHAR(80) NOT NULL,

    Capacity INT NOT NULL,

    CityId INT NOT NULL,

    Latitude FLOAT NOT NULL,
    Longitude FLOAT NOT NULL,

    ManagerEmployeeId UNIQUEIDENTIFIER NULL,

    ManagedSince DATE NULL,

    CONSTRAINT PK_Warehouse
        PRIMARY KEY (WarehouseId),

    CONSTRAINT UQ_Warehouse_Name
        UNIQUE (Name),

    CONSTRAINT CK_Warehouse_Capacity
        CHECK (Capacity > 0),

    CONSTRAINT CK_Warehouse_Latitude
        CHECK (Latitude BETWEEN -90 AND 90),

    CONSTRAINT CK_Warehouse_Longitude
        CHECK (Longitude BETWEEN -180 AND 180)
);
GO


/*------------------------------
    4.2 Employee
------------------------------*/

CREATE TABLE Operations.Employee
(
    EmployeeId UNIQUEIDENTIFIER NOT NULL,

    WarehouseId INT NOT NULL,

    CONSTRAINT PK_Employee
        PRIMARY KEY (EmployeeId)
);
GO





/*------------------------------
    5.1 Category
------------------------------*/

CREATE TABLE Catalogue.Category
(
    CategoryId INT NOT NULL,

    NameEn VARCHAR(50) NOT NULL,

    NameAr NVARCHAR(50) NOT NULL,

    Commission DECIMAL(5,2) NOT NULL,

    ParentCategoryId INT NULL,

    CONSTRAINT PK_Category
        PRIMARY KEY (CategoryId),

    CONSTRAINT UQ_Category_NameEn
        UNIQUE (NameEn),

    CONSTRAINT CK_Category_Commission
        CHECK (Commission BETWEEN 0 AND 30)
);
GO


/*------------------------------
    5.2 Item
------------------------------*/

CREATE TABLE Catalogue.Item
(
    ItemId BIGINT IDENTITY(1,1) NOT NULL,

    Title NVARCHAR(150) NOT NULL,

    Description NVARCHAR(MAX) NULL,

    ConditionScore TINYINT NOT NULL,

    Specifications NVARCHAR(MAX) NOT NULL,

    SellerMemberId UNIQUEIDENTIFIER NOT NULL,

    InspectorMemberId UNIQUEIDENTIFIER NOT NULL,

    CategoryId INT NOT NULL,

    WarehouseId INT NULL,

    ListedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Item_ListedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Item
        PRIMARY KEY (ItemId),

    CONSTRAINT CK_Item_ConditionScore
        CHECK (ConditionScore BETWEEN 1 AND 10),

    CONSTRAINT CK_Item_Specifications_JSON
        CHECK (ISJSON(Specifications) = 1),

    CONSTRAINT CK_Item_Seller_Inspector
        CHECK (SellerMemberId <> InspectorMemberId)
);
GO


/*------------------------------
    5.3 ItemPhoto
------------------------------*/

CREATE TABLE Catalogue.ItemPhoto
(
    ItemId BIGINT NOT NULL,

    PhotoPosition TINYINT NOT NULL,

    PhotoUrl VARCHAR(500) NOT NULL,

    IsMain BIT NOT NULL
        CONSTRAINT DF_ItemPhoto_IsMain DEFAULT 0,

    CONSTRAINT PK_ItemPhoto
        PRIMARY KEY (ItemId, PhotoPosition),

    CONSTRAINT CK_ItemPhoto_Position
        CHECK (PhotoPosition BETWEEN 1 AND 20)
);
GO



/*------------------------------
    6.1 Auction
------------------------------*/

CREATE TABLE Sales.Auction
(
    AuctionId INT IDENTITY(1,1) NOT NULL,

    ItemId BIGINT NOT NULL,

    StartingPrice DECIMAL(12,2) NOT NULL,

    ReservePrice DECIMAL(12,2) NULL,

    BidIncrement DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_Auction_BidIncrement DEFAULT 50.00,

    StartsAt DATETIMEOFFSET NOT NULL,

    EndsAt DATETIMEOFFSET NOT NULL,

    Status VARCHAR(20) NOT NULL
        CONSTRAINT DF_Auction_Status DEFAULT 'Draft',

    CONSTRAINT PK_Auction
        PRIMARY KEY (AuctionId),

    CONSTRAINT CK_Auction_StartingPrice
        CHECK (StartingPrice > 0),

    CONSTRAINT CK_Auction_ReservePrice
        CHECK
        (
            ReservePrice IS NULL
            OR ReservePrice >= StartingPrice
        ),

    CONSTRAINT CK_Auction_BidIncrement
        CHECK (BidIncrement > 0),

    CONSTRAINT CK_Auction_Dates
        CHECK (EndsAt > StartsAt),

    CONSTRAINT CK_Auction_Status
        CHECK
        (
            Status IN
            (
                'Draft',
                'Live',
                'Ended',
                'Cancelled'
            )
        )
);
GO


/*------------------------------
    6.2 Bid
------------------------------*/

CREATE TABLE Sales.Bid
(
    BidId BIGINT IDENTITY(1,1) NOT NULL,

    AuctionId INT NOT NULL,

    MemberId UNIQUEIDENTIFIER NOT NULL,

    Amount DECIMAL(12,2) NOT NULL,

    BidAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Bid_BidAt DEFAULT SYSDATETIME(),

    IPAddress VARCHAR(45) NOT NULL,

    CONSTRAINT PK_Bid
        PRIMARY KEY (BidId),

    CONSTRAINT UQ_Bid_Auction_Amount
        UNIQUE (AuctionId, Amount),

    CONSTRAINT CK_Bid_Amount
        CHECK (Amount > 0)
);
GO


/*------------------------------
    6.3 FollowedAuction
------------------------------*/

CREATE TABLE Sales.FollowedAuction
(
    MemberId UNIQUEIDENTIFIER NOT NULL,

    AuctionId INT NOT NULL,

    FollowedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_FollowedAuction_FollowedAt
        DEFAULT SYSDATETIME(),

    CONSTRAINT PK_FollowedAuction
        PRIMARY KEY (MemberId, AuctionId)
);
GO




/* City -> Country */

ALTER TABLE Core.City
ADD CONSTRAINT FK_City_Country
FOREIGN KEY (CountryCode)
REFERENCES Core.Country(CountryCode);
GO


/* Member -> City */

ALTER TABLE Core.Member
ADD CONSTRAINT FK_Member_City
FOREIGN KEY (CityId)
REFERENCES Core.City(CityId);
GO


/* Recursive Member -> Member */

ALTER TABLE Core.Member
ADD CONSTRAINT FK_Member_InvitedBy
FOREIGN KEY (InvitedByMemberId)
REFERENCES Core.Member(MemberId);
GO


/* Wallet -> Member */

ALTER TABLE Core.Wallet
ADD CONSTRAINT FK_Wallet_Member
FOREIGN KEY (MemberId)
REFERENCES Core.Member(MemberId);
GO


/* Warehouse -> City */

ALTER TABLE Operations.Warehouse
ADD CONSTRAINT FK_Warehouse_City
FOREIGN KEY (CityId)
REFERENCES Core.City(CityId);
GO


/* Employee -> Member */

ALTER TABLE Operations.Employee
ADD CONSTRAINT FK_Employee_Member
FOREIGN KEY (EmployeeId)
REFERENCES Core.Member(MemberId);
GO


/* Employee -> Warehouse */

ALTER TABLE Operations.Employee
ADD CONSTRAINT FK_Employee_Warehouse
FOREIGN KEY (WarehouseId)
REFERENCES Operations.Warehouse(WarehouseId);
GO


/* Warehouse -> Employee (Manager) */

ALTER TABLE Operations.Warehouse
ADD CONSTRAINT FK_Warehouse_Manager
FOREIGN KEY (ManagerEmployeeId)
REFERENCES Operations.Employee(EmployeeId);
GO


/* One employee manages at most one warehouse.
   Filtered unique index allows multiple NULL managers. */

CREATE UNIQUE INDEX UQ_Warehouse_Manager
ON Operations.Warehouse(ManagerEmployeeId)
WHERE ManagerEmployeeId IS NOT NULL;
GO


/* Recursive Category -> Category */

ALTER TABLE Catalogue.Category
ADD CONSTRAINT FK_Category_Parent
FOREIGN KEY (ParentCategoryId)
REFERENCES Catalogue.Category(CategoryId);
GO


/* Item -> Seller */

ALTER TABLE Catalogue.Item
ADD CONSTRAINT FK_Item_Seller
FOREIGN KEY (SellerMemberId)
REFERENCES Core.Member(MemberId);
GO


/* Item -> Inspector */

ALTER TABLE Catalogue.Item
ADD CONSTRAINT FK_Item_Inspector
FOREIGN KEY (InspectorMemberId)
REFERENCES Core.Member(MemberId);
GO


/* Item -> Category */

ALTER TABLE Catalogue.Item
ADD CONSTRAINT FK_Item_Category
FOREIGN KEY (CategoryId)
REFERENCES Catalogue.Category(CategoryId);
GO


/* Item -> Warehouse */

ALTER TABLE Catalogue.Item
ADD CONSTRAINT FK_Item_Warehouse
FOREIGN KEY (WarehouseId)
REFERENCES Operations.Warehouse(WarehouseId);
GO


/* ItemPhoto -> Item
   Deleting an item deletes its photos. */

ALTER TABLE Catalogue.ItemPhoto
ADD CONSTRAINT FK_ItemPhoto_Item
FOREIGN KEY (ItemId)
REFERENCES Catalogue.Item(ItemId)
ON DELETE CASCADE;
GO


/* Auction -> Item */

ALTER TABLE Sales.Auction
ADD CONSTRAINT FK_Auction_Item
FOREIGN KEY (ItemId)
REFERENCES Catalogue.Item(ItemId);
GO


/* Bid -> Auction */

ALTER TABLE Sales.Bid
ADD CONSTRAINT FK_Bid_Auction
FOREIGN KEY (AuctionId)
REFERENCES Sales.Auction(AuctionId);
GO


/* Bid -> Member */

ALTER TABLE Sales.Bid
ADD CONSTRAINT FK_Bid_Member
FOREIGN KEY (MemberId)
REFERENCES Core.Member(MemberId);
GO


/* FollowedAuction -> Member */

ALTER TABLE Sales.FollowedAuction
ADD CONSTRAINT FK_FollowedAuction_Member
FOREIGN KEY (MemberId)
REFERENCES Core.Member(MemberId);
GO


/* FollowedAuction -> Auction */

ALTER TABLE Sales.FollowedAuction
ADD CONSTRAINT FK_FollowedAuction_Auction
FOREIGN KEY (AuctionId)
REFERENCES Sales.Auction(AuctionId);
GO




ALTER TABLE Core.Member
ADD AppLanguage CHAR(2) NOT NULL
    CONSTRAINT DF_Member_AppLanguage DEFAULT 'ar';
GO

ALTER TABLE Core.Member
ADD CONSTRAINT CK_Member_AppLanguage
CHECK (AppLanguage IN ('ar', 'en'));
GO


/*==============================================================
    TASK 3.3
    ADD IsFeatured
==============================================================*/

ALTER TABLE Catalogue.Item
ADD IsFeatured BIT NOT NULL
    CONSTRAINT DF_Item_IsFeatured DEFAULT 0;
GO


/*==============================================================
    TASK 3.4
    RENAME COLUMNS
==============================================================*/

EXEC sp_rename
    'Sales.Bid.IPAddress',
    'DeviceIp',
    'COLUMN';
GO

EXEC sp_rename
    'Operations.Warehouse.Capacity',
    'MaxItems',
    'COLUMN';
GO


/*==============================================================
    TASK 3.5
    FullName -> NVARCHAR(150)
==============================================================*/

ALTER TABLE Core.Member
ALTER COLUMN FullName NVARCHAR(150) NOT NULL;
GO


/*==============================================================
    TASK 3.6
    Change MaxItems to SMALLINT
==============================================================*/


/* Drop old CHECK constraint */

ALTER TABLE Operations.Warehouse
DROP CONSTRAINT CK_Warehouse_Capacity;
GO


/* Change data type */

ALTER TABLE Operations.Warehouse
ALTER COLUMN MaxItems SMALLINT NOT NULL;
GO


/* Re-create CHECK constraint */

ALTER TABLE Operations.Warehouse
ADD CONSTRAINT CK_Warehouse_MaxItems
CHECK (MaxItems > 0 AND MaxItems <= 30000);
GO


/*==============================================================
    TASK 3.7
    Maximum Commission = 25%
==============================================================*/


/* Drop old CHECK */

ALTER TABLE Catalogue.Category
DROP CONSTRAINT CK_Category_Commission;
GO


/* Add new CHECK */

ALTER TABLE Catalogue.Category
ADD CONSTRAINT CK_Category_Commission
CHECK (Commission BETWEEN 0 AND 25);
GO


/*==============================================================
    TASK 3.8
    Add PendingReview status
    Change default status
==============================================================*/


/* Drop old status constraint */

ALTER TABLE Sales.Auction
DROP CONSTRAINT CK_Auction_Status;
GO


/* Add updated status constraint */

ALTER TABLE Sales.Auction
ADD CONSTRAINT CK_Auction_Status
CHECK
(
    Status IN
    (
        'Draft',
        'Live',
        'Ended',
        'Cancelled',
        'PendingReview'
    )
);
GO


/* Drop old default */

ALTER TABLE Sales.Auction
DROP CONSTRAINT DF_Auction_Status;
GO


/* Add new default */

ALTER TABLE Sales.Auction
ADD CONSTRAINT DF_Auction_Status
DEFAULT 'PendingReview' FOR Status;
GO


/*==============================================================
    TASK 3.9
    Add BuyNowPrice
==============================================================*/

ALTER TABLE Sales.Auction
ADD BuyNowPrice DECIMAL(12,2) NULL;
GO


ALTER TABLE Sales.Auction
ADD CONSTRAINT CK_Auction_BuyNowPrice
CHECK
(
    BuyNowPrice IS NULL
    OR BuyNowPrice > StartingPrice
);
GO


/*==============================================================
    TASK 3.10
    Mobile must be UNIQUE
==============================================================*/

ALTER TABLE Core.Member
ADD CONSTRAINT UQ_Member_Mobile
UNIQUE (Mobile);
GO


/*==============================================================
    TASK 3.11
    Add VerifiedAt
    Drop IsVerified
==============================================================*/




ALTER TABLE Core.Member
ADD VerifiedAt DATETIME2(3) NULL;
GO




ALTER TABLE Core.Member
DROP CONSTRAINT DF_Member_IsVerified;
GO




ALTER TABLE Core.Member
DROP COLUMN IsVerified;
GO


/*==============================================================
    TASK 3.12
    Create Marketing Schema
    Transfer FollowedAuction
==============================================================*/

CREATE SCHEMA Marketing;
GO


ALTER SCHEMA Marketing
TRANSFER Sales.FollowedAuction;
GO



