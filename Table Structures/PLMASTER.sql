USE [KKN]
GO

/****** Object:  Table [dbo].[PLMaster20262027]    Script Date: 09/22/2026 6:48:38 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ANSI_PADDING ON
GO

CREATE TABLE [dbo].[PLMaster20262027](
	[PLID] [int] NOT NULL,
	[PLNo] [int] NULL,
	[AccountID] [int] NULL,
	[pDate] [datetime] NULL,
	[NoofCases] [decimal](18, 4) NULL,
	[PMark] [varchar](15) NULL,
	[Other1] [varchar](60) NULL,
	[Other2] [varchar](60) NULL,
	[Other3] [varchar](60) NULL,
	[OrderNO] [varchar](50) NULL,
	[Weight] [int] NULL,
	[Company] [varchar](50) NULL,
	[Box] [varchar](10) NULL,
	[BillID] [int] NULL,
	[TransportID] [int] NULL,
	[Transport] [varchar](50) NULL,
PRIMARY KEY CLUSTERED 
(
	[PLID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO

SET ANSI_PADDING OFF
GO


