USE [SANJOS]
GO

/****** Object:  Table [dbo].[AccountOpeningBalance20262027]    Script Date: 07/27/2026 2:54:36 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[AccountOpeningBalance20262027](
	[AccountID] [int] NOT NULL,
	[OpeningBalance] [decimal](18, 4) NULL,
	[DebitOrCredit] [int] NULL,
	[BugApp] [decimal](18, 4) NULL,
PRIMARY KEY CLUSTERED 
(
	[AccountID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO


