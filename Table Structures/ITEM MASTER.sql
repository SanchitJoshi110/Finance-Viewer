USE [WSM]
GO

/****** Object:  Table [dbo].[ItemMaster]    Script Date: 09/01/2026 5:50:59 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ANSI_PADDING ON
GO

CREATE TABLE [dbo].[ItemMaster](
	[ItemID] [int] NOT NULL,		ITEM ID
	[UnitID] [int] NULL,			UNIT ID
	[LedgerID] [int] NULL,
	[Group1ID] [int] NULL,
	[Group2ID] [int] NULL,
	[BrandID] [int] NULL,
	[Item1] [varchar](255) NULL,	ITEM NAME
	[Item2] [varchar](255) NULL,
	[Item3] [varchar](255) NULL,
	[Item4] [varchar](255) NULL,
	[ItemAltCode] [varchar](25) NULL,	ITEM ALT CODE
	[ItemSize] [varchar](50) NULL,		SIZE
	[ItemType] [varchar](100) NULL,
	[SaleOrPurchase] [int] NULL,
	[TariffHeading] [varchar](100) NULL,
	[PriceList] [decimal](18, 4) NULL,
	[PurchaseRate] [decimal](18, 4) NULL,
	[OpeningBalance] [decimal](18, 4) NULL,
	[MinStockLevel] [decimal](18, 4) NULL,
	[MaxStockLevel] [decimal](18, 4) NULL,
	[Weight] [varchar](50) NULL,
	[MRP] [decimal](18, 4) NULL,
	[TaxID] [int] NULL,
	[AWt] [decimal](18, 4) NULL,
	[FWt] [decimal](18, 4) NULL,
	[PPB] [decimal](18, 4) NULL,
	[Tax] [decimal](18, 4) NULL,
	[BarCode] [varchar](13) NULL,
	[PP] [image] NULL,
	[PPS] [int] NULL,
	[Collection] [varchar](15) NULL,
	[tfBarCode] [bit] NULL CONSTRAINT [DF_ItemMaster_tfBarCode]  DEFAULT ((0)),
	[AccountID] [int] NULL,
	[Packing] [decimal](18, 4) NULL,
	[Token] [decimal](18, 4) NULL,
	[THGID] [decimal](18, 4) NULL,
	[Rebate] [decimal](18, 4) NULL,
	[Per] [varchar](10) NULL,
	[ExcisePer] [decimal](18, 4) NULL,
	[Material] [decimal](18, 4) NULL,
	[Expense] [decimal](18, 4) NULL,
	[Margin] [decimal](18, 4) NULL,
	[mRate] [decimal](18, 4) NULL,
	[Point] [decimal](18, 4) NULL,
	[WeightGain] [decimal](18, 4) NULL,
	[ProductID] [int] NULL,
	[pNar] [varchar](100) NULL,
	[DecOfRate] [int] NULL,
	[Code] [varchar](15) NULL,
	[Color] [varchar](15) NULL,
	[WT] [decimal](18, 4) NULL,
	[RatePer] [decimal](18, 4) NULL,
	[StopSale] [bit] NULL CONSTRAINT [DF_ItemMaster_StopSale]  DEFAULT ((0)),
	[DiscDate1] [datetime] NULL,
	[DiscDate2] [datetime] NULL,
	[DiscRate] [decimal](18, 4) NULL,
	[WSP] [decimal](18, 4) NULL,
	[HSNCode] [varchar](8) NULL,
	[NTQ] [bit] NULL CONSTRAINT [DF_ItemMaster_NTQ]  DEFAULT ((0)),
	[PTaxID] [int] NULL,
	[NOSTOCK] [bit] NULL CONSTRAINT [DF_ItemMaster_NOSTOCK]  DEFAULT ((0)),
	[PackUnitID] [int] NULL,
	[StopNegStk] [bit] NULL,
	[LessStkTakeAwayOnly] [bit] NULL,
	[ItemID1] [int] NULL,
	[MinRate] [decimal](18, 2) NULL,
	[RackNo] [varchar](30) NULL,
 CONSTRAINT [PK_ItemMaster] PRIMARY KEY CLUSTERED 
(
	[ItemID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO

SET ANSI_PADDING OFF
GO


