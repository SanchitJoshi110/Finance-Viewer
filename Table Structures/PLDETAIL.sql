USE [KKN]
GO

/****** Object:  Table [dbo].[PLDetail20262027]    Script Date: 09/22/2026 6:49:33 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ANSI_PADDING ON
GO

CREATE TABLE [dbo].[PLDetail20262027](
	[PLID] [int] NOT NULL,
	[ItemID] [int] NOT NULL,
	[Qnty] [decimal](18, 4) NULL,
	[NoOfCases] [decimal](18, 4) NULL,
	[Weight] [decimal](18, 4) NULL,
	[SrNo] [int] NULL,
	[IBRNo] [varchar](20) NULL,
	[Item1] [varchar](255) NULL,
	[UnitID] [int] NULL,
	[ItemSize] [varchar](10) NULL,
	[Wt] [decimal](18, 4) NULL,
	[NetWt] [decimal](18, 4) NULL,
	[vDec] [int] NULL,
	[Box] [varchar](10) NULL,
	[Desc1] [varchar](200) NULL,
	[Desc2] [varchar](200) NULL,
	[ItemAltCode] [varchar](25) NULL,
	[BillID] [int] NULL
) ON [PRIMARY]

GO

SET ANSI_PADDING OFF
GO


