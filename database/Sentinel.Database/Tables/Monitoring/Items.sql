CREATE TABLE [monitoring].[Items]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [HostId] BIGINT NOT NULL,
    [HostInterfaceId] BIGINT NULL,
    [TemplateId] BIGINT NULL,
    [TemplateItemId] BIGINT NULL,
    [Name] NVARCHAR(256) NOT NULL,
    [Key] NVARCHAR(256) NOT NULL,
    [ItemType] INT NOT NULL,
    [ValueType] INT NOT NULL,
    [ParametersJson] NVARCHAR(MAX) NULL,
    [Unit] NVARCHAR(32) NULL,

    [IntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_Items_IntervalSeconds] DEFAULT (60),

    [TimeoutSeconds] INT NOT NULL
        CONSTRAINT [DF_Items_TimeoutSeconds] DEFAULT (5),

    [HistoryRetentionDays] INT NOT NULL
        CONSTRAINT [DF_Items_HistoryRetentionDays] DEFAULT (30),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Items_IsEnabled] DEFAULT (1),

    CONSTRAINT [PK_Items]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_Items_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_Items_HostInterfaces]
        FOREIGN KEY ([HostId], [HostInterfaceId])
        REFERENCES [monitoring].[HostInterfaces]
        (
            [HostId],
            [Id]
        ),

    CONSTRAINT [FK_Items_HostTemplates]
        FOREIGN KEY ([HostId], [TemplateId])
        REFERENCES [templates].[HostTemplates]
        (
            [HostId],
            [TemplateId]
        ),

    CONSTRAINT [FK_Items_TemplateItems]
        FOREIGN KEY ([TemplateId], [TemplateItemId])
        REFERENCES [templates].[TemplateItems]
        (
            [TemplateId],
            [Id]
        ),

    CONSTRAINT [UQ_Items_HostId_Key]
        UNIQUE ([HostId], [Key]),

    CONSTRAINT [CK_Items_TemplateConsistency]
        CHECK (
            (
                [TemplateId] IS NULL
                AND [TemplateItemId] IS NULL
            )
            OR
            (
                [TemplateId] IS NOT NULL
                AND [TemplateItemId] IS NOT NULL
            )
        ),

    CONSTRAINT [CK_Items_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Items_Key]
        CHECK (LEN(TRIM([Key])) > 0),

    CONSTRAINT [CK_Items_ItemType]
        CHECK ([ItemType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_Items_ValueType]
        CHECK ([ValueType] IN (1, 2, 3, 4)),

    CONSTRAINT [CK_Items_IntervalSeconds]
        CHECK ([IntervalSeconds] > 0),

    CONSTRAINT [CK_Items_TimeoutSeconds]
        CHECK ([TimeoutSeconds] > 0),

    CONSTRAINT [CK_Items_HistoryRetentionDays]
        CHECK ([HistoryRetentionDays] > 0),

    CONSTRAINT [CK_Items_ParametersJson]
        CHECK (
            [ParametersJson] IS NULL
            OR ISJSON([ParametersJson]) = 1
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Items_HostInterface]
    ON [monitoring].[Items] ([HostId], [HostInterfaceId]);
GO

CREATE NONCLUSTERED INDEX [IX_Items_Enabled]
    ON [monitoring].[Items] ([HostId], [Id])
    WHERE [IsEnabled] = 1;
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_Items_HostId_TemplateItemId]
    ON [monitoring].[Items] ([HostId], [TemplateItemId])
    WHERE [TemplateItemId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_Items_TemplateItemId]
    ON [monitoring].[Items] ([TemplateItemId])
    INCLUDE ([HostId], [TemplateId])
    WHERE [TemplateItemId] IS NOT NULL;
GO