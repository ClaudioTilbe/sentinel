CREATE TABLE [templates].[TemplateItems]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [TemplateId] BIGINT NOT NULL,
    [Name] NVARCHAR(256) NOT NULL,
    [Key] NVARCHAR(256) NOT NULL,
    [ItemType] INT NOT NULL,
    [ValueType] INT NOT NULL,
    [ParametersJson] NVARCHAR(MAX) NULL,
    [Unit] NVARCHAR(32) NULL,

    [IntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_TemplateItems_IntervalSeconds]
        DEFAULT (60),

    [TimeoutSeconds] INT NOT NULL
        CONSTRAINT [DF_TemplateItems_TimeoutSeconds]
        DEFAULT (5),

    [HistoryRetentionDays] INT NOT NULL
        CONSTRAINT [DF_TemplateItems_HistoryRetentionDays]
        DEFAULT (30),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_TemplateItems_IsEnabled]
        DEFAULT (1),

    CONSTRAINT [PK_TemplateItems]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_TemplateItems_Templates]
        FOREIGN KEY ([TemplateId])
        REFERENCES [templates].[Templates] ([Id]),

    CONSTRAINT [UQ_TemplateItems_TemplateId_Key]
        UNIQUE ([TemplateId], [Key]),

    CONSTRAINT [UQ_TemplateItems_TemplateId_Id]
        UNIQUE ([TemplateId], [Id]),

    CONSTRAINT [CK_TemplateItems_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_TemplateItems_Key]
        CHECK (LEN(TRIM([Key])) > 0),

    CONSTRAINT [CK_TemplateItems_ItemType]
        CHECK ([ItemType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_TemplateItems_ValueType]
        CHECK ([ValueType] IN (1, 2, 3, 4)),

    CONSTRAINT [CK_TemplateItems_IntervalSeconds]
        CHECK ([IntervalSeconds] > 0),

    CONSTRAINT [CK_TemplateItems_TimeoutSeconds]
        CHECK ([TimeoutSeconds] > 0),

    CONSTRAINT [CK_TemplateItems_HistoryRetentionDays]
        CHECK ([HistoryRetentionDays] > 0),

    CONSTRAINT [CK_TemplateItems_ParametersJson]
        CHECK (
            [ParametersJson] IS NULL
            OR ISJSON([ParametersJson]) = 1
        )
);
GO