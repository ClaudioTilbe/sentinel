CREATE TABLE [discovery].[DiscoveryRules]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [ProxyId] BIGINT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [IpRange] NVARCHAR(2048) NOT NULL,

    [IntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_DiscoveryRules_IntervalSeconds]
        DEFAULT (1800),

    [MaxConcurrency] INT NOT NULL
        CONSTRAINT [DF_DiscoveryRules_MaxConcurrency]
        DEFAULT (16),

    [Status] INT NOT NULL
        CONSTRAINT [DF_DiscoveryRules_Status]
        DEFAULT (0),

    [LastExecutionStartedAtUtc] DATETIME2(7) NULL,
    [LastExecutionCompletedAtUtc] DATETIME2(7) NULL,
    [LastSuccessfulExecutionAtUtc] DATETIME2(7) NULL,
    [LastError] NVARCHAR(2048) NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_DiscoveryRules_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_DiscoveryRules_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_DiscoveryRules]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_DiscoveryRules_Proxies]
        FOREIGN KEY ([ProxyId])
        REFERENCES [distributed].[Proxies] ([Id]),

    CONSTRAINT [UQ_DiscoveryRules_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_DiscoveryRules_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_DiscoveryRules_IpRange]
        CHECK (LEN(TRIM([IpRange])) > 0),

    CONSTRAINT [CK_DiscoveryRules_IntervalSeconds]
        CHECK ([IntervalSeconds] > 0),

    CONSTRAINT [CK_DiscoveryRules_MaxConcurrency]
        CHECK ([MaxConcurrency] BETWEEN 1 AND 256),

    CONSTRAINT [CK_DiscoveryRules_Status]
        CHECK ([Status] IN (0, 1, 2, 3)),

    CONSTRAINT [CK_DiscoveryRules_ExecutionDates]
        CHECK (
            [LastExecutionCompletedAtUtc] IS NULL
            OR (
                [LastExecutionStartedAtUtc] IS NOT NULL
                AND [LastExecutionCompletedAtUtc]
                    >= [LastExecutionStartedAtUtc]
            )
        ),

    CONSTRAINT [CK_DiscoveryRules_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveryRules_Enabled]
    ON [discovery].[DiscoveryRules]
    (
        [ProxyId],
        [LastExecutionStartedAtUtc]
    )
    INCLUDE ([IntervalSeconds])
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveryRules_ProxyId]
    ON [discovery].[DiscoveryRules] ([ProxyId])
    WHERE [ProxyId] IS NOT NULL;
GO