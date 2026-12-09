USE [SANJOS]
GO

/****** Object:  Table [dbo].[VoucherDetail20262027]    Script Date: 07/27/2026 2:48:56 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ANSI_PADDING ON
GO

CREATE TABLE [dbo].[VoucherDetail20262027](
	[fVID] [int] NULL,
	[fDate] [datetime] NULL,
	[fSno] [int] NULL,
	[fVno] [int] NULL,
	[VRID] [int] NULL,
	[BookID] [int] NULL,
	[BookID1] [int] NULL,
	[Type] [varchar](50) NULL,
	[AccountID] [int] NULL,
	[AccountID2] [int] NULL,
	[fNar] [varchar](200) NULL,
	[Amount] [decimal](18, 2) NULL, AMOUNT
	[DC] [int] NULL, DEBIT OR CREDIT
	[VED] [int] NULL,
	[ClearanceDate] [datetime] NULL,
	[Form36] [varchar](50) NULL,
	[FormC] [varchar](50) NULL,
	[ItemDesc] [varchar](200) NULL,
	[Quantity] [decimal](18, 4) NULL,
	[GrNo] [varchar](50) NULL,
	[GrDate] [datetime] NULL,
	[Transport] [varchar](50) NULL,
	[BillID] [int] NULL,
	[BillNo] [int] NULL,
	[LOCK] [bit] NULL DEFAULT ((0)),
	[ID] [int] NULL,
	[FormCDate] [datetime] NULL,
	[rID] [int] NULL,
	[cID] [int] NULL,
	[TransID] [int] NULL,
	[vCleared] [bit] NULL DEFAULT ((0)),
	[Remarks] [varchar](35) NULL,
	[DCID] [int] NULL,
	[DtTime] [date] NULL,
	[vAdmCheck] [bit] NULL DEFAULT ((0)),
	[VehicleNo] [varchar](50) NULL,
	[LockData] [bit] NULL DEFAULT ((0)),
	[FVNOC] [varchar](20) NULL,
	[TRADE] [varchar](100) NULL,
	[TRID] [int] NULL,
	[TRType] [varchar](2) NULL,
	[HsnCode] [varchar](8) NULL,
	[PBILLNO] [varchar](20) NULL,
	[PBILLDATE] [datetime] NULL,
	[PBILLID] [int] NULL,
	[REVID] [int] NULL,
	[SCNOTEID] [int] NULL,
	[PDNOTEID] [int] NULL,
	[DocType] [varchar](10) NULL,
	[DocID] [int] NULL,
	[DocNo] [varchar](20) NULL,
	[AnnualGST] [bit] NULL DEFAULT ((0)),
	[GSTRDate] [datetime] NULL,
	[NonITC] [bit] NULL DEFAULT ((0)),
	[ACID] [int] NULL,
	[ASSAMT] [int] NULL,
	[TDSPER] [int] NULL,
	[Challan_ID] [int] NULL
) ON [PRIMARY]

GO

SET ANSI_PADDING OFF
GO


