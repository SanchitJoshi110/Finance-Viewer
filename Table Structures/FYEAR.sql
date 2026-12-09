USE [WSML]
GO

/****** Object:  Table [dbo].[fYear]    Script Date: 07/28/2026 12:50:03 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ANSI_PADDING ON
GO

CREATE TABLE [dbo].[fYear](
	[CompID] [int] NULL,
	[fYear] [varchar](50) NULL,
	[dtFrom] [datetime] NULL,
	[dtTo] [datetime] NULL,
	[Def] [int] NULL,
	[GP] [decimal](18, 4) NULL,
	[CS] [decimal](18, 4) NULL,
	[Tblcnt] [bit] NULL CONSTRAINT [DF_fYear_Tblcnt]  DEFAULT ((0)),
	[Version] [int] NULL,
	[ID] [int] IDENTITY(1,1) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO

SET ANSI_PADDING OFF
GO


